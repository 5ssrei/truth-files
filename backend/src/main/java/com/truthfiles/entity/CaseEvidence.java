package com.truthfiles.entity;

import jakarta.persistence.*;

/** 案件證據設定。keyEvidence / redHerring / points 為計分用機密，不回傳 API。 */
@Entity
@Table(name = "case_evidence")
public class CaseEvidence {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "case_evidence_id")
    private Long id;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Column(name = "evidence_id", nullable = false)
    private Long evidenceId;
    @Column(name = "found_location", nullable = false)
    private String foundLocation;
    @Column(name = "related_case_suspect_id")
    private Long relatedCaseSuspectId;
    @Column(name = "is_key_evidence", nullable = false)
    private boolean keyEvidence;
    @Column(name = "is_red_herring", nullable = false)
    private boolean redHerring;
    @Column(nullable = false)
    private Integer points;
    @Column(name = "display_order", nullable = false)
    private Integer displayOrder;
    @jakarta.persistence.Enumerated(jakarta.persistence.EnumType.STRING)
    @Column(name = "obtained_by", nullable = false)
    private EvidenceSource obtainedBy = EvidenceSource.INVESTIGATE;

    protected CaseEvidence() {}

    public Long getId() { return id; }
    public Long getCaseId() { return caseId; }
    public Long getEvidenceId() { return evidenceId; }
    public String getFoundLocation() { return foundLocation; }
    public Long getRelatedCaseSuspectId() { return relatedCaseSuspectId; }
    public boolean isKeyEvidence() { return keyEvidence; }
    public boolean isRedHerring() { return redHerring; }
    public Integer getPoints() { return points; }
    public Integer getDisplayOrder() { return displayOrder; }
    public EvidenceSource getObtainedBy() { return obtainedBy; }
}
