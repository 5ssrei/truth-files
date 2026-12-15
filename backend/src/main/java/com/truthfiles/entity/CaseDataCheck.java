package com.truthfiles.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.math.BigDecimal;

/** 警政資料庫查證任務。querySpec 是機密（怎麼算標準答案），不可回傳 API。 */
@Entity
@Table(name = "case_data_checks")
public class CaseDataCheck {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "case_data_check_id")
    private Long id;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Column(name = "check_order", nullable = false)
    private Integer checkOrder;
    @Column(nullable = false)
    private String title;
    @Column(nullable = false)
    private String question;
    @Enumerated(EnumType.STRING)
    @Column(name = "answer_type", nullable = false)
    private DataAnswerType answerType;
    @Column(name = "query_spec", nullable = false, columnDefinition = "json")
    private String querySpec;
    @Column(nullable = false)
    private BigDecimal tolerance;
    @Column(name = "unlock_case_evidence_id", nullable = false)
    private Long unlockCaseEvidenceId;

    protected CaseDataCheck() {}

    public Long getId() { return id; }
    public Long getCaseId() { return caseId; }
    public Integer getCheckOrder() { return checkOrder; }
    public String getTitle() { return title; }
    public String getQuestion() { return question; }
    public DataAnswerType getAnswerType() { return answerType; }
    public String getQuerySpec() { return querySpec; }
    public BigDecimal getTolerance() { return tolerance; }
    public Long getUnlockCaseEvidenceId() { return unlockCaseEvidenceId; }
}
