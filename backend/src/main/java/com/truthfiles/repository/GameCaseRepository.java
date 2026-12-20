package com.truthfiles.repository;

import com.truthfiles.entity.CaseStatus;
import com.truthfiles.entity.GameCase;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface GameCaseRepository extends JpaRepository<GameCase, Long> {
    List<GameCase> findByStatusOrderByDifficultyAscIdAsc(CaseStatus status);

    List<GameCase> findByStatusOrderByCaseCodeAsc(CaseStatus status);

    Optional<GameCase> findByIdAndStatus(Long id, CaseStatus status);
}
