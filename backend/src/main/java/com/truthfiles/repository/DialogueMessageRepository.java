package com.truthfiles.repository;

import com.truthfiles.entity.DialogueMessage;
import com.truthfiles.entity.DialogueSender;
import java.util.Collection;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DialogueMessageRepository extends JpaRepository<DialogueMessage, Long> {
    List<DialogueMessage> findBySessionIdAndSenderInOrderByIdAsc(Long sessionId, Collection<DialogueSender> senders);
}
