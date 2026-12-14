package com.truthfiles.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "cases")
public class GameCase {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "case_id")
    private Long id;

    @Column(name = "case_code", nullable = false)
    private String caseCode;
    @Column(nullable = false)
    private String title;
    @Column(nullable = false)
    private String summary;
    @Column(nullable = false, columnDefinition = "TEXT")
    private String background;
    private String location;
    @Column(nullable = false)
    private Integer difficulty;
    @Column(name = "max_score", nullable = false)
    private Integer maxScore;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private CaseStatus status;

    protected GameCase() {}

    public Long getId() { return id; }
    public String getCaseCode() { return caseCode; }
    public String getTitle() { return title; }
    public String getSummary() { return summary; }
    public String getBackground() { return background; }
    public String getLocation() { return location; }
    public Integer getDifficulty() { return difficulty; }
    public Integer getMaxScore() { return maxScore; }
    public CaseStatus getStatus() { return status; }
}
