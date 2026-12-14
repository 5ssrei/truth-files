package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "accusations")
public class Accusation {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "accusation_id")
    private Long id;
    @Column(name = "progress_id", nullable = false)
    private Long progressId;
    @Column(name = "accused_case_suspect_id", nullable = false)
    private Long accusedCaseSuspectId;
    private String reasoning;
    @Column(name = "is_correct", nullable = false)
    private boolean correct;
    @Column(name = "score_awarded", nullable = false)
    private int scoreAwarded;
    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    protected Accusation() {}

    public Accusation(Long progressId, Long accusedCaseSuspectId, String reasoning, boolean correct, int scoreAwarded) {
        this.progressId = progressId;
        this.accusedCaseSuspectId = accusedCaseSuspectId;
        this.reasoning = reasoning;
        this.correct = correct;
        this.scoreAwarded = scoreAwarded;
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Long getProgressId() { return progressId; }
    public Long getAccusedCaseSuspectId() { return accusedCaseSuspectId; }
    public String getReasoning() { return reasoning; }
    public boolean isCorrect() { return correct; }
    public int getScoreAwarded() { return scoreAwarded; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
