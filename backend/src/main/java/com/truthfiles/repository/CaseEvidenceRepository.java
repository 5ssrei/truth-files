package com.truthfiles.repository;

import com.truthfiles.dto.LocationDto;
import com.truthfiles.entity.CaseEvidence;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CaseEvidenceRepository extends JpaRepository<CaseEvidence, Long> {

    List<CaseEvidence> findByCaseIdAndFoundLocationOrderByDisplayOrderAscIdAsc(Long caseId, String foundLocation);

    @Query("""
            select new com.truthfiles.dto.LocationDto(ce.foundLocation, count(ce))
            from CaseEvidence ce
            where ce.caseId = :caseId
            group by ce.foundLocation
            order by min(ce.displayOrder), ce.foundLocation
            """)
    List<LocationDto> findLocations(@Param("caseId") Long caseId);
}
