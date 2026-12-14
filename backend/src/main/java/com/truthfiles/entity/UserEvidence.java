package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "user_evidence")
public class UserEvidence {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "user_evidence_id")
    private Long id;
    @Column(name = "progress_id", nullable = false)
    private Long progressId;
    @Column(name = "case_evidence_id", nullable = false)
    private Long caseEvidenceId;
    @Column(name = "collected_at", nullable = false)
    private LocalDateTime collectedAt;
    @Column(name = "ai_analysis", columnDefinition = "TEXT")
    private String aiAnalysis;

    protected UserEvidence() {}

    public UserEvidence(Long progressId, Long caseEvidenceId) {
        this.progressId = progressId;
        this.caseEvidenceId = caseEvidenceId;
        this.collectedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Long getProgressId() { return progressId; }
    public Long getCaseEvidenceId() { return caseEvidenceId; }
    public LocalDateTime getCollectedAt() { return collectedAt; }
    public String getAiAnalysis() { return aiAnalysis; }
}
