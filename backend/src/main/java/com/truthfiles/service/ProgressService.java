package com.truthfiles.service;

import com.truthfiles.dto.EvidenceDto;
import com.truthfiles.dto.HintDto;
import com.truthfiles.dto.HintResponse;
import com.truthfiles.dto.InvestigateResponse;
import com.truthfiles.dto.ProgressDto;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.CaseEvidence;
import com.truthfiles.entity.Evidence;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.entity.UserEvidence;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.CaseClueRepository;
import com.truthfiles.repository.CaseEvidenceRepository;
import com.truthfiles.repository.EvidenceRepository;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.UserCaseProgressRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProgressService {

    static final String CLUE_PREFIX = "case_clue_id=";

    private final CaseService caseService;
    private final UserCaseProgressRepository progressRepo;
    private final CaseEvidenceRepository caseEvidenceRepo;
    private final EvidenceRepository evidenceRepo;
    private final UserEvidenceRepository userEvidenceRepo;
    private final CaseClueRepository caseClueRepo;
    private final InvestigationLogRepository logRepo;
    private final ScoringService scoring;

    public ProgressService(CaseService caseService, UserCaseProgressRepository progressRepo,
                           CaseEvidenceRepository caseEvidenceRepo, EvidenceRepository evidenceRepo,
                           UserEvidenceRepository userEvidenceRepo, CaseClueRepository caseClueRepo,
                           InvestigationLogRepository logRepo, ScoringService scoring) {
        this.caseService = caseService;
        this.progressRepo = progressRepo;
        this.caseEvidenceRepo = caseEvidenceRepo;
        this.evidenceRepo = evidenceRepo;
        this.userEvidenceRepo = userEvidenceRepo;
        this.caseClueRepo = caseClueRepo;
        this.logRepo = logRepo;
        this.scoring = scoring;
    }

    /** 開始案件；已開始過則回傳既有進度（冪等）。 */
    @Transactional
    public ProgressDto start(Long userId, Long caseId) {
        caseService.requirePublished(caseId);
        UserCaseProgress p = progressRepo.findByUserIdAndCaseId(userId, caseId).orElseGet(() -> {
            try {
                return progressRepo.saveAndFlush(new UserCaseProgress(userId, caseId));
            } catch (DataIntegrityViolationException race) {
                throw ApiException.conflict("案件已開始，請重新整理");
            }
        });
        return toDto(p);
    }

    @Transactional(readOnly = true)
    public ProgressDto get(Long userId, Long progressId) {
        return toDto(owned(userId, progressId, false));
    }

    /** 調查地點：取得該地點所有尚未取得的證據（Transaction + 鎖定進度列）。 */
    @Transactional
    public InvestigateResponse investigate(Long userId, Long progressId, String location) {
        UserCaseProgress p = owned(userId, progressId, true);
        requireInProgress(p);
        String loc = location.trim();
        List<CaseEvidence> atLocation =
                caseEvidenceRepo.findByCaseIdAndFoundLocationAndObtainedByOrderByDisplayOrderAscIdAsc(
                        p.getCaseId(), loc, com.truthfiles.entity.EvidenceSource.INVESTIGATE);
        if (atLocation.isEmpty()) throw ApiException.notFound("找不到此調查地點");

        logRepo.save(new InvestigationLog(p.getId(), ActionType.VISIT_LOCATION, null, null, loc));

        var alreadyHave = userEvidenceRepo.findCaseEvidenceIdsByProgressId(p.getId());
        List<CaseEvidence> fresh = atLocation.stream().filter(ce -> !alreadyHave.contains(ce.getId())).toList();
        Map<Long, Evidence> evidenceById = evidenceRepo
                .findAllById(fresh.stream().map(CaseEvidence::getEvidenceId).toList()).stream()
                .collect(Collectors.toMap(Evidence::getId, Function.identity()));

        List<EvidenceDto> collected = new ArrayList<>();
        for (CaseEvidence ce : fresh) {
            UserEvidence ue = userEvidenceRepo.save(new UserEvidence(p.getId(), ce.getId()));
            logRepo.save(new InvestigationLog(p.getId(), ActionType.COLLECT_EVIDENCE, ce.getId(), null, null));
            Evidence e = evidenceById.get(ce.getEvidenceId());
            collected.add(new EvidenceDto(ce.getId(), e.getName(), e.getCategory(), e.getDescription(),
                    e.getImageUrl(), ce.getFoundLocation(), ue.getCollectedAt()));
        }
        return new InvestigateResponse(loc, collected, alreadyHave.size() + collected.size());
    }

    @Transactional(readOnly = true)
    public List<EvidenceDto> inventory(Long userId, Long progressId) {
        UserCaseProgress p = owned(userId, progressId, false);
        return userEvidenceRepo.findInventory(p.getId());
    }

    /** 偵探提示：給下一則已解鎖且尚未使用的線索，提示次數 +1（破案時扣分）。 */
    @Transactional
    public HintResponse hint(Long userId, Long progressId) {
        UserCaseProgress p = owned(userId, progressId, true);
        requireInProgress(p);
        Set<String> used = logRepo.findByProgressIdAndActionType(p.getId(), ActionType.REQUEST_HINT).stream()
                .map(InvestigationLog::getDetail)
                .collect(Collectors.toSet());
        HintDto next = caseClueRepo.findUnlocked(p.getCaseId(), p.getId()).stream()
                .filter(h -> !used.contains(CLUE_PREFIX + h.caseClueId()))
                .findFirst()
                .orElseThrow(() -> ApiException.conflict("目前沒有新的提示，請先收集更多證據"));
        p.incrementHints();
        logRepo.save(new InvestigationLog(p.getId(), ActionType.REQUEST_HINT, null, null,
                CLUE_PREFIX + next.caseClueId()));
        return new HintResponse(next.content(), next.hintLevel(), p.getHintsUsed(), scoring.hintPenalty());
    }

    /** 已使用過的提示（依使用順序），讓 APP 重新開啟時仍可看到。 */
    @Transactional(readOnly = true)
    public List<HintDto> usedHints(Long userId, Long progressId) {
        UserCaseProgress p = owned(userId, progressId, false);
        List<Long> ids = logRepo.findByProgressIdAndActionType(p.getId(), ActionType.REQUEST_HINT).stream()
                .sorted(java.util.Comparator.comparing(InvestigationLog::getId))
                .map(InvestigationLog::getDetail)
                .filter(d -> d != null && d.startsWith(CLUE_PREFIX))
                .map(d -> Long.valueOf(d.substring(CLUE_PREFIX.length())))
                .toList();
        if (ids.isEmpty()) return List.of();
        Map<Long, HintDto> byId = caseClueRepo.findHintsByIds(ids).stream()
                .collect(Collectors.toMap(HintDto::caseClueId, Function.identity()));
        return ids.stream().map(byId::get).filter(java.util.Objects::nonNull).toList();
    }

    /** 取得屬於此玩家的進度；他人的進度一律回 404，不透露是否存在。 */
    UserCaseProgress owned(Long userId, Long progressId, boolean forUpdate) {
        UserCaseProgress progress =
                (forUpdate ? progressRepo.findByIdForUpdate(progressId) : progressRepo.findById(progressId))
                        .filter(p -> p.getUserId().equals(userId))
                        .orElseThrow(() -> ApiException.notFound("找不到遊戲進度"));
        caseService.rejectLocked(progress.getCaseId()); // 封存案件無法開案，這裡是第二層保護
        return progress;
    }

    static void requireInProgress(UserCaseProgress p) {
        if (!p.isInProgress()) throw ApiException.conflict("此案件已結束");
    }

    ProgressDto toDto(UserCaseProgress p) {
        return new ProgressDto(p.getId(), p.getCaseId(), p.getStatus(), p.getScore(), p.getHintsUsed(),
                p.getAttempts(), p.isInProgress() ? scoring.attemptsLeft(p.getAttempts()) : 0,
                p.getStartedAt(), p.getCompletedAt());
    }
}
