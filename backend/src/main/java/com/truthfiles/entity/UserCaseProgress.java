package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "user_case_progress")
public class UserCaseProgress {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "progress_id")
    private Long id;
    @Column(name = "user_id", nullable = false)
    private Long userId;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private ProgressStatus status = ProgressStatus.IN_PROGRESS;
    @Column(nullable = false)
    private int score;
    @Column(name = "hints_used", nullable = false)
    private int hintsUsed;
    @Column(nullable = false)
    private int attempts;
    @Column(name = "started_at", nullable = false)
    private LocalDateTime startedAt;
    @Column(name = "completed_at")
    private LocalDateTime completedAt;

    protected UserCaseProgress() {}

    public UserCaseProgress(Long userId, Long caseId) {
        this.userId = userId;
        this.caseId = caseId;
    }

    @PrePersist
    void onCreate() {
        if (startedAt == null) startedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Long getUserId() { return userId; }
    public Long getCaseId() { return caseId; }
    public ProgressStatus getStatus() { return status; }
    public int getScore() { return score; }
    public int getHintsUsed() { return hintsUsed; }
    public int getAttempts() { return attempts; }
    public LocalDateTime getStartedAt() { return startedAt; }
    public LocalDateTime getCompletedAt() { return completedAt; }

    public boolean isInProgress() { return status == ProgressStatus.IN_PROGRESS; }

    public void incrementHints() { hintsUsed++; }
    public void incrementAttempts() { attempts++; }

    public void markSolved(int finalScore) {
        status = ProgressStatus.SOLVED;
        score = finalScore;
        completedAt = LocalDateTime.now();
    }

    public void markFailed() {
        status = ProgressStatus.FAILED;
        score = 0;
        completedAt = LocalDateTime.now();
    }
}
