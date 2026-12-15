package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "dialogue_sessions")
public class DialogueSession {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "session_id")
    private Long id;
    @Column(name = "progress_id", nullable = false)
    private Long progressId;
    @Column(name = "case_suspect_id", nullable = false)
    private Long caseSuspectId;
    @Column(name = "message_count", nullable = false)
    private int messageCount;
    @Column(name = "started_at", nullable = false)
    private LocalDateTime startedAt;
    @Column(name = "ended_at")
    private LocalDateTime endedAt;

    protected DialogueSession() {}

    public DialogueSession(Long progressId, Long caseSuspectId) {
        this.progressId = progressId;
        this.caseSuspectId = caseSuspectId;
        this.startedAt = LocalDateTime.now();
    }

    /** message_count 只計玩家提問次數（用來限制每位嫌疑犯的審問次數）。 */
    public void incrementQuestions() { messageCount++; }

    public Long getId() { return id; }
    public Long getProgressId() { return progressId; }
    public Long getCaseSuspectId() { return caseSuspectId; }
    public int getMessageCount() { return messageCount; }
    public LocalDateTime getStartedAt() { return startedAt; }
    public LocalDateTime getEndedAt() { return endedAt; }
}
