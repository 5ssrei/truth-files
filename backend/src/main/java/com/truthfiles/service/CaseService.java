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
import java.util.stream.Stream;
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

    /** 案件列表：可遊玩的案件在前，封存檔案（只有公開摘要）依編號排在後面。 */
    public List<CaseSummaryDto> list() {
        var published = cases.findByStatusOrderByDifficultyAscIdAsc(CaseStatus.PUBLISHED).stream()
                .map(c -> new CaseSummaryDto(c.getId(), c.getCaseCode(), c.getTitle(), c.getSummary(),
                        c.getLocation(), c.getDifficulty(), c.getMaxScore(), c.getStatus()));
        var locked = cases.findByStatusOrderByCaseCodeAsc(CaseStatus.LOCKED).stream()
                .map(c -> new CaseSummaryDto(c.getId(), c.getCaseCode(), c.getTitle(), c.getSummary(),
                        null, c.getDifficulty(), null, c.getStatus()));
        return Stream.concat(published, locked).toList();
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

    /** 封存檔案一律回 423，不提供任何內容。 */
    public void rejectLocked(Long caseId) {
        if (cases.findByIdAndStatus(caseId, CaseStatus.LOCKED).isPresent()) {
            throw ApiException.locked("此檔案尚未解密");
        }
    }

    GameCase requirePublished(Long caseId) {
        rejectLocked(caseId);
        return cases.findByIdAndStatus(caseId, CaseStatus.PUBLISHED)
                .orElseThrow(() -> ApiException.notFound("找不到案件"));
    }
}
