package com.truthfiles.service;

import com.truthfiles.dto.AccusationResultDto;
import com.truthfiles.dto.AccuseRequest;
import com.truthfiles.dto.SolutionRevealDto;
import com.truthfiles.entity.Accusation;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.CaseSolution;
import com.truthfiles.entity.CaseSuspect;
import com.truthfiles.entity.GameCase;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.entity.ProgressStatus;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.AccusationRepository;
import com.truthfiles.repository.CaseDataCheckRepository;
import com.truthfiles.repository.CaseSolutionRepository;
import com.truthfiles.repository.UserDataCheckRepository;
import com.truthfiles.repository.CaseSuspectRepository;
import com.truthfiles.repository.GameCaseRepository;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.SuspectRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 指認兇手與計分（對應 queries.sql #20 的 Transaction）。 */
@Service
public class AccusationService {

    private final ProgressService progressService;
    private final GameCaseRepository caseRepo;
    private final CaseSuspectRepository caseSuspectRepo;
    private final SuspectRepository suspectRepo;
    private final CaseSolutionRepository solutionRepo;
    private final UserEvidenceRepository userEvidenceRepo;
    private final AccusationRepository accusationRepo;
    private final InvestigationLogRepository logRepo;
    private final ScoringService scoring;
    private final CaseDataCheckRepository dataCheckRepo;
    private final UserDataCheckRepository userDataCheckRepo;

    public AccusationService(ProgressService progressService, GameCaseRepository caseRepo,
                             CaseSuspectRepository caseSuspectRepo, SuspectRepository suspectRepo,
                             CaseSolutionRepository solutionRepo, UserEvidenceRepository userEvidenceRepo,
                             AccusationRepository accusationRepo, InvestigationLogRepository logRepo,
                             ScoringService scoring, CaseDataCheckRepository dataCheckRepo,
                             UserDataCheckRepository userDataCheckRepo) {
        this.progressService = progressService;
        this.caseRepo = caseRepo;
        this.caseSuspectRepo = caseSuspectRepo;
        this.suspectRepo = suspectRepo;
        this.solutionRepo = solutionRepo;
        this.userEvidenceRepo = userEvidenceRepo;
        this.accusationRepo = accusationRepo;
        this.logRepo = logRepo;
        this.scoring = scoring;
        this.dataCheckRepo = dataCheckRepo;
        this.userDataCheckRepo = userDataCheckRepo;
    }

    @Transactional
    public AccusationResultDto accuse(Long userId, Long progressId, AccuseRequest req) {
        UserCaseProgress p = progressService.owned(userId, progressId, true); // SELECT ... FOR UPDATE
        ProgressService.requireInProgress(p);
        requireDataChecksDone(p);

        CaseSuspect accused = caseSuspectRepo.findByIdAndCaseId(req.caseSuspectId(), p.getCaseId())
                .orElseThrow(() -> ApiException.badRequest("此嫌疑犯不屬於本案件"));
        CaseSolution solution = solutionRepo.findByCaseId(p.getCaseId())
                .orElseThrow(() -> new IllegalStateException("案件缺少標準答案 case_id=" + p.getCaseId()));
        GameCase gameCase = caseRepo.findById(p.getCaseId()).orElseThrow();

        boolean correct = solution.getMurdererCaseSuspectId().equals(accused.getId());
        int wrongBefore = p.getAttempts(); // 仍在進行中代表之前的指認都錯誤
        int awarded = correct
                ? scoring.score(gameCase.getMaxScore(), userEvidenceRepo.sumKeyEvidencePoints(p.getId()),
                        p.getHintsUsed(), wrongBefore)
                : 0;

        p.incrementAttempts();
        if (correct) {
            p.markSolved(awarded);
        } else if (p.getAttempts() >= scoring.maxAttempts()) {
            p.markFailed();
        }

        accusationRepo.save(new Accusation(p.getId(), accused.getId(), req.reasoning(), correct, awarded));
        logRepo.save(new InvestigationLog(p.getId(), ActionType.ACCUSE, null, accused.getId(),
                correct ? "correct" : "wrong"));

        SolutionRevealDto reveal = p.getStatus() == ProgressStatus.SOLVED ? reveal(solution) : null;
        return new AccusationResultDto(correct, awarded, p.getStatus(), p.getAttempts(),
                p.isInProgress() ? scoring.attemptsLeft(p.getAttempts()) : 0, reveal);
    }

    /** 有警政資料庫查證任務的案件，全部完成前不能指認（不計入指認次數）。 */
    private void requireDataChecksDone(UserCaseProgress p) {
        long total = dataCheckRepo.countByCaseId(p.getCaseId());
        if (total == 0) return;
        long done = userDataCheckRepo.countByProgressIdAndSolvedAtIsNotNull(p.getId());
        if (done < total) {
            throw ApiException.conflict("還缺少關鍵查證：請先到「警政資料庫」完成查證任務（已完成 " + done + "／" + total + "）");
        }
    }

    /** 破案後重新查看解答；尚未破案（含 FAILED）一律拒絕，不揭露答案。 */
    @Transactional(readOnly = true)
    public SolutionRevealDto solution(Long userId, Long progressId) {
        UserCaseProgress p = progressService.owned(userId, progressId, false);
        if (p.getStatus() != ProgressStatus.SOLVED) throw ApiException.conflict("案件尚未破案");
        return reveal(solutionRepo.findByCaseId(p.getCaseId()).orElseThrow());
    }

    private SolutionRevealDto reveal(CaseSolution s) {
        CaseSuspect murderer = caseSuspectRepo.findById(s.getMurdererCaseSuspectId()).orElseThrow();
        String name = suspectRepo.findById(murderer.getSuspectId()).map(x -> x.getName()).orElse(null);
        return new SolutionRevealDto(murderer.getId(), name, s.getMotive(), s.getMethod(), s.getExplanation());
    }
}
