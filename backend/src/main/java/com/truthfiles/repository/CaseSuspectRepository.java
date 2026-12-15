package com.truthfiles.repository;

import com.truthfiles.dto.SuspectDto;
import com.truthfiles.entity.CaseSuspect;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CaseSuspectRepository extends JpaRepository<CaseSuspect, Long> {

    /** JOIN suspects，只選公開欄位（對應 queries.sql #1）。 */
    @Query("""
            select new com.truthfiles.dto.SuspectDto(cs.id, s.name, s.age, s.occupation, s.personality,
                   s.publicProfile, s.avatarUrl, cs.relationToVictim, cs.publicAlibi)
            from CaseSuspect cs join Suspect s on s.id = cs.suspectId
            where cs.caseId = :caseId
            order by cs.displayOrder, cs.id
            """)
    List<SuspectDto> findPublicByCaseId(@Param("caseId") Long caseId);

    Optional<CaseSuspect> findByIdAndCaseId(Long id, Long caseId);

    List<CaseSuspect> findByCaseIdOrderByDisplayOrderAscIdAsc(Long caseId);
}
