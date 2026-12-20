package com.truthfiles.service;

import com.truthfiles.dto.BoardLinkDto;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.BoardLinkRepository;
import com.truthfiles.repository.CaseSuspectRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 線索牆紅線：玩家的推理筆記，重新整理或換裝置後仍在。不影響計分，也不透露是否連對。 */
@Service
public class BoardLinkService {

    private final ProgressService progressService;
    private final UserEvidenceRepository userEvidenceRepo;
    private final CaseSuspectRepository caseSuspectRepo;
    private final BoardLinkRepository links;

    public BoardLinkService(ProgressService progressService, UserEvidenceRepository userEvidenceRepo,
                            CaseSuspectRepository caseSuspectRepo, BoardLinkRepository links) {
        this.progressService = progressService;
        this.userEvidenceRepo = userEvidenceRepo;
        this.caseSuspectRepo = caseSuspectRepo;
        this.links = links;
    }

    @Transactional(readOnly = true)
    public List<BoardLinkDto> list(Long userId, Long progressId) {
        return links.findByProgressId(progressService.owned(userId, progressId, false).getId());
    }

    /** 重複連線結果相同（冪等）。 */
    @Transactional
    public void add(Long userId, Long progressId, Long caseEvidenceId, Long caseSuspectId) {
        UserCaseProgress p = progressService.owned(userId, progressId, true);
        if (!userEvidenceRepo.existsByProgressIdAndCaseEvidenceId(p.getId(), caseEvidenceId)) {
            throw ApiException.badRequest("只能連接已取得的證據");
        }
        caseSuspectRepo.findByIdAndCaseId(caseSuspectId, p.getCaseId())
                .orElseThrow(() -> ApiException.badRequest("此嫌疑犯不屬於本案件"));
        links.add(p.getId(), caseEvidenceId, caseSuspectId);
    }

    /** 沒有這條線時也視為成功（冪等）。 */
    @Transactional
    public void remove(Long userId, Long progressId, Long caseEvidenceId, Long caseSuspectId) {
        links.remove(progressService.owned(userId, progressId, true).getId(), caseEvidenceId, caseSuspectId);
    }
}
