package com.truthfiles.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "case_clues")
public class CaseClue {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "case_clue_id")
    private Long id;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Column(name = "clue_id", nullable = false)
    private Long clueId;
    @Column(name = "required_case_evidence_id")
    private Long requiredCaseEvidenceId;
    @Column(name = "hint_level", nullable = false)
    private Integer hintLevel;
    @Column(name = "unlock_order", nullable = false)
    private Integer unlockOrder;

    protected CaseClue() {}

    public Long getId() { return id; }
    public Long getCaseId() { return caseId; }
    public Long getClueId() { return clueId; }
    public Long getRequiredCaseEvidenceId() { return requiredCaseEvidenceId; }
    public Integer getHintLevel() { return hintLevel; }
    public Integer getUnlockOrder() { return unlockOrder; }
}
