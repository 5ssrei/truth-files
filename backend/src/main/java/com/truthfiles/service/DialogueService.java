package com.truthfiles.service;

import com.truthfiles.ai.AiMessage;
import com.truthfiles.ai.AiOutputGuard;
import com.truthfiles.ai.EvidenceFact;
import com.truthfiles.ai.PromptBuilder;
import com.truthfiles.config.AiProperties;
import com.truthfiles.dto.DialogueHistoryDto;
import com.truthfiles.dto.DialogueMessageDto;
import com.truthfiles.dto.DialogueRequest;
import com.truthfiles.dto.DialogueResponse;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.CaseSolution;
import com.truthfiles.entity.CaseSuspect;
import com.truthfiles.entity.DialogueMessage;
import com.truthfiles.entity.DialogueSender;
import com.truthfiles.entity.DialogueSession;
import com.truthfiles.entity.GameCase;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.entity.Suspect;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.CaseEvidenceRepository;
import com.truthfiles.repository.CaseSolutionRepository;
import com.truthfiles.repository.CaseSuspectRepository;
import com.truthfiles.repository.DialogueMessageRepository;
import com.truthfiles.repository.DialogueSessionRepository;
import com.truthfiles.repository.GameCaseRepository;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.SuspectRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * AI 嫌疑犯審問。流程分三段，避免在呼叫 AI（可能數十秒）時佔住資料庫鎖：
 * ① 讀取並檢查（唯讀 Transaction）→ ② 呼叫 AI＋驗證輸出（無 Transaction）→ ③ 鎖定進度列、再次檢查次數並寫入（Transaction）。
 */
@Service
public class DialogueService {

    static final String FALLBACK = "……（沉默片刻）這個問題，我不想回答。";
    private static final Set<DialogueSender> VISIBLE = EnumSet.of(DialogueSender.PLAYER, DialogueSender.SUSPECT);

    private final ProgressService progressService;
    private final GameCaseRepository caseRepo;
    private final CaseSuspectRepository caseSuspectRepo;
    private final SuspectRepository suspectRepo;
    private final CaseEvidenceRepository caseEvidenceRepo;
    private final UserEvidenceRepository userEvidenceRepo;
    private final CaseSolutionRepository solutionRepo;
    private final DialogueSessionRepository sessionRepo;
    private final DialogueMessageRepository messageRepo;
    private final InvestigationLogRepository logRepo;
    private final AiGateway ai;
    private final AiProperties props;
    private final TransactionTemplate tx;
    private final TransactionTemplate readTx;

    public DialogueService(ProgressService progressService, GameCaseRepository caseRepo,
                           CaseSuspectRepository caseSuspectRepo, SuspectRepository suspectRepo,
                           CaseEvidenceRepository caseEvidenceRepo, UserEvidenceRepository userEvidenceRepo,
                           CaseSolutionRepository solutionRepo, DialogueSessionRepository sessionRepo,
                           DialogueMessageRepository messageRepo, InvestigationLogRepository logRepo,
                           AiGateway ai, AiProperties props, PlatformTransactionManager txManager) {
        this.progressService = progressService;
        this.caseRepo = caseRepo;
        this.caseSuspectRepo = caseSuspectRepo;
        this.suspectRepo = suspectRepo;
        this.caseEvidenceRepo = caseEvidenceRepo;
        this.userEvidenceRepo = userEvidenceRepo;
        this.solutionRepo = solutionRepo;
        this.sessionRepo = sessionRepo;
        this.messageRepo = messageRepo;
        this.logRepo = logRepo;
        this.ai = ai;
        this.props = props;
        this.tx = new TransactionTemplate(txManager);
        this.readTx = new TransactionTemplate(txManager);
        this.readTx.setReadOnly(true);
    }

    /** 與某位嫌疑犯的對話紀錄（只含玩家與嫌疑犯的發言）。 */
    public DialogueHistoryDto history(Long userId, Long progressId, Long caseSuspectId) {
        return readTx.execute(st -> {
            UserCaseProgress p = progressService.owned(userId, progressId, false);
            requireSuspect(p, caseSuspectId);
            return sessionRepo.findByProgressIdAndCaseSuspectId(p.getId(), caseSuspectId)
                    .map(s -> new DialogueHistoryDto(caseSuspectId,
                            messageRepo.findBySessionIdAndSenderInOrderByIdAsc(s.getId(), VISIBLE).stream()
                                    .map(DialogueService::toDto).toList(),
                            questionsLeft(s.getMessageCount())))
                    .orElseGet(() -> new DialogueHistoryDto(caseSuspectId, List.of(), props.maxMessagesPerSuspect()));
        });
    }

    public DialogueResponse talk(Long userId, Long progressId, DialogueRequest req) {
        String question = req.message().strip();
        if (question.isEmpty()) throw ApiException.badRequest("請輸入問題");
        if (question.codePointCount(0, question.length()) > props.maxMessageLength()) {
            throw ApiException.badRequest("問題太長（最多 " + props.maxMessageLength() + " 字）");
        }

        // ① 讀取與檢查
        Prepared prep = readTx.execute(st -> prepare(userId, progressId, req, question));

        // ② 呼叫 AI（不持有 Transaction）
        AiGateway.Result result = ai.generate("審問 case_suspect_id=" + req.caseSuspectId(),
                prep.systemPrompt(), prep.conversation(), prep.guard(), props.maxReplyLength(), FALLBACK);

        // ③ 寫入
        return tx.execute(st -> save(userId, progressId, req, prep.playerText(), result));
    }

    private record Prepared(String systemPrompt, List<AiMessage> conversation, AiOutputGuard.Context guard,
                            String playerText) {}

    private Prepared prepare(Long userId, Long progressId, DialogueRequest req, String question) {
        UserCaseProgress p = progressService.owned(userId, progressId, false);
        ProgressService.requireInProgress(p);
        CaseSuspect cs = requireSuspect(p, req.caseSuspectId());
        GameCase c = caseRepo.findById(p.getCaseId()).orElseThrow(() -> ApiException.notFound("找不到案件"));

        List<CaseSuspect> all = caseSuspectRepo.findByCaseIdOrderByDisplayOrderAscIdAsc(p.getCaseId());
        Map<Long, Suspect> people = suspectRepo.findAllById(all.stream().map(CaseSuspect::getSuspectId).toList())
                .stream().collect(Collectors.toMap(Suspect::getId, Function.identity()));
        Suspect me = people.get(cs.getSuspectId());

        List<EvidenceFact> collected = userEvidenceRepo.findCollectedFacts(p.getId());
        EvidenceFact presented = null;
        if (req.presentedEvidenceId() != null) {
            presented = collected.stream().filter(e -> e.caseEvidenceId().equals(req.presentedEvidenceId())).findFirst()
                    .orElseThrow(() -> ApiException.badRequest("只能出示已取得的證據"));
        }

        DialogueSession session = sessionRepo.findByProgressIdAndCaseSuspectId(p.getId(), cs.getId()).orElse(null);
        if (session != null && session.getMessageCount() >= props.maxMessagesPerSuspect()) {
            throw tooMany();
        }
        List<DialogueMessage> past = session == null ? List.of()
                : messageRepo.findBySessionIdAndSenderInOrderByIdAsc(session.getId(), VISIBLE);

        String playerText = presented == null ? question : "〔出示證據：" + presented.name() + "〕" + question;
        List<AiMessage> convo = new ArrayList<>();
        int from = Math.max(0, past.size() - props.historyWindow());
        for (DialogueMessage m : past.subList(from, past.size())) {
            convo.add(m.getSender() == DialogueSender.PLAYER ? AiMessage.user(m.getContent()) : AiMessage.model(m.getContent()));
        }
        while (!convo.isEmpty() && convo.get(0).role() != AiMessage.Role.USER) convo.remove(0); // Gemini 需以 user 開頭
        convo.add(AiMessage.user(playerText));

        boolean murderer = solutionRepo.findByCaseId(p.getCaseId())
                .map(CaseSolution::getMurdererCaseSuspectId).map(cs.getId()::equals).orElse(false);

        // 允許的字詞：玩家說過的話、已取得證據、公開資料；非兇手的角色設定本身也是可說的內容
        StringBuilder allowed = new StringBuilder(playerText);
        past.stream().filter(m -> m.getSender() == DialogueSender.PLAYER).forEach(m -> allowed.append('\n').append(m.getContent()));
        collected.forEach(e -> allowed.append('\n').append(e.name()).append(' ').append(e.description()));
        appendPublic(allowed, c, all, people);
        if (!murderer) allowed.append('\n').append(cs.getAiPersonaPrompt());

        List<EvidenceFact> uncollected = uncollected(p.getCaseId(), collected);
        List<String> secrets = new ArrayList<>();
        all.forEach(x -> secrets.add(x.getSecretNotes()));
        solutionRepo.findByCaseId(p.getCaseId()).ifPresent(sol -> {
            secrets.add(sol.getMethod());
            secrets.add(sol.getMotive());
            secrets.add(sol.getExplanation());
        });
        AiOutputGuard.Context guard = new AiOutputGuard.Context(murderer, names(all, people),
                AiOutputGuard.forbiddenTerms(uncollected, secrets, allowed.toString()));

        String system = PromptBuilder.suspect(c, me, cs, collected, presented, props.maxReplyLength());
        return new Prepared(system, convo, guard, playerText);
    }

    private DialogueResponse save(Long userId, Long progressId, DialogueRequest req, String playerText,
                                  AiGateway.Result result) {
        UserCaseProgress p = progressService.owned(userId, progressId, true);
        ProgressService.requireInProgress(p);
        DialogueSession session = sessionRepo.findByProgressIdAndCaseSuspectId(p.getId(), req.caseSuspectId())
                .orElseGet(() -> {
                    try {
                        return sessionRepo.saveAndFlush(new DialogueSession(p.getId(), req.caseSuspectId()));
                    } catch (DataIntegrityViolationException race) {
                        throw ApiException.conflict("請重新送出");
                    }
                });
        if (session.getMessageCount() >= props.maxMessagesPerSuspect()) throw tooMany();
        session.incrementQuestions();
        sessionRepo.save(session);

        DialogueMessage q = messageRepo.save(new DialogueMessage(session.getId(), DialogueSender.PLAYER, playerText, null));
        if (!result.flags().isEmpty()) {
            messageRepo.save(new DialogueMessage(session.getId(), DialogueSender.SYSTEM,
                    "AI 輸出被驗證擋下：" + String.join("；", result.flags()) + (result.fallback() ? "（改用固定回覆）" : ""), null));
        }
        DialogueMessage a = messageRepo.save(new DialogueMessage(session.getId(), DialogueSender.SUSPECT, result.text(),
                result.tokensUsed()));
        logRepo.save(new InvestigationLog(p.getId(), ActionType.TALK_SUSPECT, req.presentedEvidenceId(),
                req.caseSuspectId(), "tokens=" + result.tokensUsed() + (result.fallback() ? ",fallback" : "")));
        return new DialogueResponse(toDto(q), toDto(a), questionsLeft(session.getMessageCount()));
    }

    // ---------------------------------------------------------------- helpers（AnalysisService 共用）

    CaseSuspect requireSuspect(UserCaseProgress p, Long caseSuspectId) {
        return caseSuspectRepo.findByIdAndCaseId(caseSuspectId, p.getCaseId())
                .orElseThrow(() -> ApiException.notFound("找不到此嫌疑犯"));
    }

    List<EvidenceFact> uncollected(Long caseId, List<EvidenceFact> collected) {
        Set<Long> have = collected.stream().map(EvidenceFact::caseEvidenceId).collect(Collectors.toSet());
        return caseEvidenceRepo.findFactsByCaseId(caseId).stream().filter(e -> !have.contains(e.caseEvidenceId())).toList();
    }

    static void appendPublic(StringBuilder sb, GameCase c, List<CaseSuspect> all, Map<Long, Suspect> people) {
        sb.append('\n').append(c.getTitle()).append(' ').append(c.getLocation()).append(' ')
                .append(c.getSummary()).append(' ').append(c.getBackground());
        for (CaseSuspect x : all) {
            Suspect s = people.get(x.getSuspectId());
            sb.append('\n').append(s.getName()).append(' ').append(s.getOccupation()).append(' ')
                    .append(s.getPublicProfile()).append(' ').append(x.getRelationToVictim()).append(' ')
                    .append(x.getPublicAlibi());
        }
    }

    static List<String> names(List<CaseSuspect> all, Map<Long, Suspect> people) {
        return all.stream().map(x -> people.get(x.getSuspectId()).getName()).toList();
    }

    private int questionsLeft(int used) {
        return Math.max(0, props.maxMessagesPerSuspect() - used);
    }

    private ApiException tooMany() {
        return new ApiException(HttpStatus.TOO_MANY_REQUESTS, "對這位嫌疑犯的審問次數已用完");
    }

    private static DialogueMessageDto toDto(DialogueMessage m) {
        return new DialogueMessageDto(m.getId(), m.getSender().name(), m.getContent(), m.getCreatedAt());
    }
}
