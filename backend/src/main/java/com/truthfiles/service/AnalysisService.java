package com.truthfiles.service;

import com.truthfiles.ai.AiMessage;
import com.truthfiles.ai.AiOutputGuard;
import com.truthfiles.ai.EvidenceFact;
import com.truthfiles.ai.PromptBuilder;
import com.truthfiles.config.AiProperties;
import com.truthfiles.dto.AnalysisResponse;
import com.truthfiles.dto.AnalyzeRequest;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.CaseSuspect;
import com.truthfiles.entity.GameCase;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.entity.Suspect;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.CaseSolutionRepository;
import com.truthfiles.repository.CaseSuspectRepository;
import com.truthfiles.repository.GameCaseRepository;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.SuspectRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * AI 證據分析（不扣分，每案有次數上限）。prompt 只含公開資料與玩家選的證據，不含任何機密或解答。
 */
@Service
public class AnalysisService {

    static final String FALLBACK = "這幾件證據之間的關聯還不明確。試著換個組合，或再多搜集一些證據。";

    private final ProgressService progressService;
    private final DialogueService dialogue;
    private final GameCaseRepository caseRepo;
    private final CaseSuspectRepository caseSuspectRepo;
    private final SuspectRepository suspectRepo;
    private final UserEvidenceRepository userEvidenceRepo;
    private final CaseSolutionRepository solutionRepo;
    private final InvestigationLogRepository logRepo;
    private final AiGateway ai;
    private final AiProperties props;
    private final TransactionTemplate tx;
    private final TransactionTemplate readTx;

    public AnalysisService(ProgressService progressService, DialogueService dialogue, GameCaseRepository caseRepo,
                           CaseSuspectRepository caseSuspectRepo, SuspectRepository suspectRepo,
                           UserEvidenceRepository userEvidenceRepo, CaseSolutionRepository solutionRepo,
                           InvestigationLogRepository logRepo, AiGateway ai, AiProperties props,
                           PlatformTransactionManager txManager) {
        this.progressService = progressService;
        this.dialogue = dialogue;
        this.caseRepo = caseRepo;
        this.caseSuspectRepo = caseSuspectRepo;
        this.suspectRepo = suspectRepo;
        this.userEvidenceRepo = userEvidenceRepo;
        this.solutionRepo = solutionRepo;
        this.logRepo = logRepo;
        this.ai = ai;
        this.props = props;
        this.tx = new TransactionTemplate(txManager);
        this.readTx = new TransactionTemplate(txManager);
        this.readTx.setReadOnly(true);
    }

    /** 剩餘分析次數。 */
    public int analysesLeft(Long userId, Long progressId) {
        return readTx.execute(st -> left(progressService.owned(userId, progressId, false).getId()));
    }

    public AnalysisResponse analyze(Long userId, Long progressId, AnalyzeRequest req) {
        List<Long> ids = new ArrayList<>(new LinkedHashSet<>(req.caseEvidenceIds()));
        if (ids.size() < 2) throw ApiException.badRequest("請選 2～3 件不同的證據");

        Prepared prep = readTx.execute(st -> prepare(userId, progressId, ids));
        AiGateway.Result result = ai.generate("證據分析", prep.systemPrompt(),
                List.of(AiMessage.user("請分析這幾件證據之間的關聯與矛盾。")), prep.guard(),
                props.maxReplyLength() * 2, FALLBACK);

        return tx.execute(st -> {
            UserCaseProgress p = progressService.owned(userId, progressId, true);
            ProgressService.requireInProgress(p);
            if (left(p.getId()) <= 0) throw tooMany();
            String detail = "ids=" + ids.stream().map(String::valueOf).collect(Collectors.joining(","))
                    + ";tokens=" + result.tokensUsed() + (result.fallback() ? ";fallback" : "")
                    + (result.flags().isEmpty() ? "" : ";flags=" + String.join("|", result.flags()));
            logRepo.save(new InvestigationLog(p.getId(), ActionType.ANALYZE_EVIDENCE, ids.get(0), null, detail));
            return new AnalysisResponse(ids, result.text(), left(p.getId()));
        });
    }

    private record Prepared(String systemPrompt, AiOutputGuard.Context guard) {}

    private Prepared prepare(Long userId, Long progressId, List<Long> ids) {
        UserCaseProgress p = progressService.owned(userId, progressId, false);
        ProgressService.requireInProgress(p);
        if (left(p.getId()) <= 0) throw tooMany();

        List<EvidenceFact> collected = userEvidenceRepo.findCollectedFacts(p.getId());
        Map<Long, EvidenceFact> byId = collected.stream()
                .collect(Collectors.toMap(EvidenceFact::caseEvidenceId, Function.identity()));
        List<EvidenceFact> selected = new ArrayList<>();
        for (Long id : ids) {
            EvidenceFact e = byId.get(id);
            if (e == null) throw ApiException.badRequest("只能分析已取得的證據");
            selected.add(e);
        }

        GameCase c = caseRepo.findById(p.getCaseId()).orElseThrow(() -> ApiException.notFound("找不到案件"));
        List<CaseSuspect> all = caseSuspectRepo.findByCaseIdOrderByDisplayOrderAscIdAsc(p.getCaseId());
        Map<Long, Suspect> people = suspectRepo.findAllById(all.stream().map(CaseSuspect::getSuspectId).toList())
                .stream().collect(Collectors.toMap(Suspect::getId, Function.identity()));
        List<String> summaries = all.stream().map(x -> {
            Suspect s = people.get(x.getSuspectId());
            return s.getName() + "（" + x.getRelationToVictim() + "）說法：" + x.getPublicAlibi();
        }).toList();

        StringBuilder allowed = new StringBuilder();
        collected.forEach(e -> allowed.append('\n').append(e.name()).append(' ').append(e.description()));
        DialogueService.appendPublic(allowed, c, all, people);
        List<String> secrets = new ArrayList<>();
        all.forEach(x -> secrets.add(x.getSecretNotes()));
        solutionRepo.findByCaseId(p.getCaseId()).ifPresent(sol -> {
            secrets.add(sol.getMethod());
            secrets.add(sol.getMotive());
            secrets.add(sol.getExplanation());
        });
        AiOutputGuard.Context guard = new AiOutputGuard.Context(false, DialogueService.names(all, people),
                AiOutputGuard.forbiddenTerms(dialogue.uncollected(p.getCaseId(), collected), secrets, allowed.toString()));

        return new Prepared(PromptBuilder.analysis(c, summaries, selected, props.maxReplyLength() * 2), guard);
    }

    private int left(Long progressId) {
        long used = logRepo.findByProgressIdAndActionType(progressId, ActionType.ANALYZE_EVIDENCE).size();
        return (int) Math.max(0, props.maxAnalysesPerCase() - used);
    }

    private ApiException tooMany() {
        return new ApiException(HttpStatus.TOO_MANY_REQUESTS, "本案的 AI 分析次數已用完");
    }
}
