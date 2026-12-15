package com.truthfiles.service;

import com.truthfiles.dto.CaseDetailDto;
import com.truthfiles.dto.CaseSummaryDto;
import com.truthfiles.dto.LocationDto;
import com.truthfiles.dto.SuspectDto;
import com.truthfiles.entity.CaseStatus;
import com.truthfiles.entity.GameCase;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.CaseDataCheckRepository;
import com.truthfiles.repository.CaseEvidenceRepository;
import com.truthfiles.repository.CaseSuspectRepository;
import com.truthfiles.repository.GameCaseRepository;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class CaseService {

    private final GameCaseRepository cases;
    private final CaseSuspectRepository caseSuspects;
    private final CaseEvidenceRepository caseEvidence;
    private final CaseDataCheckRepository dataChecks;

    public CaseService(GameCaseRepository cases, CaseSuspectRepository caseSuspects,
                       CaseEvidenceRepository caseEvidence, CaseDataCheckRepository dataChecks) {
        this.cases = cases;
        this.caseSuspects = caseSuspects;
        this.caseEvidence = caseEvidence;
        this.dataChecks = dataChecks;
    }

    public List<CaseSummaryDto> listPublished() {
        return cases.findByStatusOrderByDifficultyAscIdAsc(CaseStatus.PUBLISHED).stream()
                .map(c -> new CaseSummaryDto(c.getId(), c.getCaseCode(), c.getTitle(), c.getSummary(),
                        c.getLocation(), c.getDifficulty(), c.getMaxScore()))
                .toList();
    }

    public CaseDetailDto detail(Long caseId) {
        GameCase c = requirePublished(caseId);
        return new CaseDetailDto(c.getId(), c.getCaseCode(), c.getTitle(), c.getSummary(), c.getBackground(),
                c.getLocation(), c.getDifficulty(), c.getMaxScore(), (int) dataChecks.countByCaseId(c.getId()));
    }

    public List<SuspectDto> suspects(Long caseId) {
        requirePublished(caseId);
        return caseSuspects.findPublicByCaseId(caseId);
    }

    public List<LocationDto> locations(Long caseId) {
        requirePublished(caseId);
        return caseEvidence.findLocations(caseId);
    }

    GameCase requirePublished(Long caseId) {
        return cases.findByIdAndStatus(caseId, CaseStatus.PUBLISHED)
                .orElseThrow(() -> ApiException.notFound("找不到案件"));
    }
}
