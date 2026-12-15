package com.truthfiles.repository;

import com.truthfiles.entity.CaseDataCheck;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CaseDataCheckRepository extends JpaRepository<CaseDataCheck, Long> {

    List<CaseDataCheck> findByCaseIdOrderByCheckOrderAsc(Long caseId);

    Optional<CaseDataCheck> findByIdAndCaseId(Long id, Long caseId);

    long countByCaseId(Long caseId);
}
