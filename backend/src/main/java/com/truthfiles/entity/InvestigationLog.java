package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "investigation_logs")
public class InvestigationLog {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "log_id")
    private Long id;
    @Column(name = "progress_id", nullable = false)
    private Long progressId;
    @Enumerated(EnumType.STRING)
    @Column(name = "action_type", nullable = false)
    private ActionType actionType;
    @Column(name = "case_evidence_id")
    private Long caseEvidenceId;
    @Column(name = "case_suspect_id")
    private Long caseSuspectId;
    private String detail;
    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    protected InvestigationLog() {}

    public InvestigationLog(Long progressId, ActionType actionType, Long caseEvidenceId, Long caseSuspectId, String detail) {
        this.progressId = progressId;
        this.actionType = actionType;
        this.caseEvidenceId = caseEvidenceId;
        this.caseSuspectId = caseSuspectId;
        this.detail = detail == null ? null : detail.substring(0, Math.min(detail.length(), 500));
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Long getProgressId() { return progressId; }
    public ActionType getActionType() { return actionType; }
    public Long getCaseEvidenceId() { return caseEvidenceId; }
    public Long getCaseSuspectId() { return caseSuspectId; }
    public String getDetail() { return detail; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
