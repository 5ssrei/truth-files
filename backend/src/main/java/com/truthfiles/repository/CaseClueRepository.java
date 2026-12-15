package com.truthfiles.repository;

import com.truthfiles.dto.HintDto;
import com.truthfiles.entity.CaseClue;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CaseClueRepository extends JpaRepository<CaseClue, Long> {

    /** 已解鎖的線索：不需證據，或玩家已取得所需證據（對應 queries.sql #4）。 */
    @Query("""
            select new com.truthfiles.dto.HintDto(cc.id, c.content, cc.hintLevel)
            from CaseClue cc join Clue c on c.id = cc.clueId
            where cc.caseId = :caseId
              and (cc.requiredCaseEvidenceId is null
                   or exists (select 1 from UserEvidence ue
                              where ue.progressId = :progressId
                                and ue.caseEvidenceId = cc.requiredCaseEvidenceId))
            order by cc.unlockOrder, cc.id
            """)
    List<HintDto> findUnlocked(@Param("caseId") Long caseId, @Param("progressId") Long progressId);

    @Query("""
            select new com.truthfiles.dto.HintDto(cc.id, c.content, cc.hintLevel)
            from CaseClue cc join Clue c on c.id = cc.clueId
            where cc.id in :ids
            """)
    List<HintDto> findHintsByIds(@Param("ids") List<Long> ids);
}
