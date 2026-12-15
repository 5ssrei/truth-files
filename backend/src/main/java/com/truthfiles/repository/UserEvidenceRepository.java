package com.truthfiles.repository;

import com.truthfiles.dto.EvidenceDto;
import com.truthfiles.entity.UserEvidence;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserEvidenceRepository extends JpaRepository<UserEvidence, Long> {

    boolean existsByProgressIdAndCaseEvidenceId(Long progressId, Long caseEvidenceId);

    long countByProgressId(Long progressId);

    /** 已取得的案件證據 ID（搜查時一次查出，取代逐件 exists 查詢）。 */
    @Query("select ue.caseEvidenceId from UserEvidence ue where ue.progressId = :progressId")
    java.util.Set<Long> findCaseEvidenceIdsByProgressId(@Param("progressId") Long progressId);

    /** 證據背包（對應 queries.sql #3）。 */
    @Query("""
            select new com.truthfiles.dto.EvidenceDto(ce.id, e.name, e.category, e.description, e.imageUrl,
                   ce.foundLocation, ue.collectedAt)
            from UserEvidence ue
            join CaseEvidence ce on ce.id = ue.caseEvidenceId
            join Evidence e on e.id = ce.evidenceId
            where ue.progressId = :progressId
            order by ue.collectedAt, ce.displayOrder, ce.id
            """)
    List<EvidenceDto> findInventory(@Param("progressId") Long progressId);

    /** 玩家已取得證據的文字（AI prompt 用，僅後端）。 */
    @Query("""
            select new com.truthfiles.ai.EvidenceFact(ce.id, e.name, e.description)
            from UserEvidence ue
            join CaseEvidence ce on ce.id = ue.caseEvidenceId
            join Evidence e on e.id = ce.evidenceId
            where ue.progressId = :progressId
            order by ue.collectedAt, ce.displayOrder, ce.id
            """)
    List<com.truthfiles.ai.EvidenceFact> findCollectedFacts(@Param("progressId") Long progressId);

    /** 玩家已取得的關鍵證據分數總和（計分用）。 */
    @Query("""
            select coalesce(sum(ce.points), 0)
            from UserEvidence ue join CaseEvidence ce on ce.id = ue.caseEvidenceId
            where ue.progressId = :progressId and ce.keyEvidence = true
            """)
    Long sumKeyEvidencePoints(@Param("progressId") Long progressId);
}
