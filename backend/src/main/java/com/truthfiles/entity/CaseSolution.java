package com.truthfiles.entity;

import jakarta.persistence.*;

/** 標準答案（機密）。只有 AccusationService 讀取，破案後才揭露 explanation。 */
@Entity
@Table(name = "case_solutions")
public class CaseSolution {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "solution_id")
    private Long id;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Column(name = "murderer_case_suspect_id", nullable = false)
    private Long murdererCaseSuspectId;
    @Column(nullable = false)
    private String motive;
    @Column(nullable = false)
    private String method;
    @Column(nullable = false, columnDefinition = "TEXT")
    private String explanation;

    protected CaseSolution() {}

    public CaseSolution(Long caseId, Long murdererCaseSuspectId, String motive, String method, String explanation) {
        this.caseId = caseId;
        this.murdererCaseSuspectId = murdererCaseSuspectId;
        this.motive = motive;
        this.method = method;
        this.explanation = explanation;
    }

    public Long getId() { return id; }
    public Long getCaseId() { return caseId; }
    public Long getMurdererCaseSuspectId() { return murdererCaseSuspectId; }
    public String getMotive() { return motive; }
    public String getMethod() { return method; }
    public String getExplanation() { return explanation; }
}
