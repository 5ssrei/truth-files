package com.truthfiles.repository;

import com.truthfiles.entity.CaseSolution;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CaseSolutionRepository extends JpaRepository<CaseSolution, Long> {
    Optional<CaseSolution> findByCaseId(Long caseId);
}
