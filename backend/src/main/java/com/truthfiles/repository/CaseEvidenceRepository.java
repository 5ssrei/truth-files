package com.truthfiles.repository;

import com.truthfiles.dto.LocationDto;
import com.truthfiles.entity.CaseEvidence;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CaseEvidenceRepository extends JpaRepository<CaseEvidence, Long> {

    /** 搜查地點可取得的證據（不含警政資料庫查證才能解鎖的證據）。 */
    List<CaseEvidence> findByCaseIdAndFoundLocationAndObtainedByOrderByDisplayOrderAscIdAsc(
            Long caseId, String foundLocation, com.truthfiles.entity.EvidenceSource obtainedBy);

    @Query("""
            select new com.truthfiles.dto.LocationDto(ce.foundLocation, count(ce))
            from CaseEvidence ce
            where ce.caseId = :caseId and ce.obtainedBy = com.truthfiles.entity.EvidenceSource.INVESTIGATE
            group by ce.foundLocation
            order by min(ce.displayOrder), ce.foundLocation
            """)
    List<LocationDto> findLocations(@Param("caseId") Long caseId);

    /** 本案全部證據的文字（AI 驗證用，僅後端）。 */
    @Query("""
            select new com.truthfiles.ai.EvidenceFact(ce.id, e.name, e.description)
            from CaseEvidence ce join Evidence e on e.id = ce.evidenceId
            where ce.caseId = :caseId
            order by ce.displayOrder, ce.id
            """)
    List<com.truthfiles.ai.EvidenceFact> findFactsByCaseId(@Param("caseId") Long caseId);
}
