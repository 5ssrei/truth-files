package com.truthfiles.repository;

import com.truthfiles.entity.Accusation;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AccusationRepository extends JpaRepository<Accusation, Long> {
    List<Accusation> findByProgressIdOrderByIdAsc(Long progressId);
}
