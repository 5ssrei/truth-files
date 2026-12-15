package com.truthfiles.repository;

import com.truthfiles.entity.DialogueSession;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DialogueSessionRepository extends JpaRepository<DialogueSession, Long> {
    Optional<DialogueSession> findByProgressIdAndCaseSuspectId(Long progressId, Long caseSuspectId);
}
