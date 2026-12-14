package com.truthfiles.entity;

import jakarta.persistence.*;

/** 案件中的嫌疑犯。secretNotes / aiPersonaPrompt 為機密，僅供後端使用，絕不可放進 DTO。 */
@Entity
@Table(name = "case_suspects")
public class CaseSuspect {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "case_suspect_id")
    private Long id;
    @Column(name = "case_id", nullable = false)
    private Long caseId;
    @Column(name = "suspect_id", nullable = false)
    private Long suspectId;
    @Column(name = "relation_to_victim")
    private String relationToVictim;
    @Column(name = "public_alibi")
    private String publicAlibi;
    @Column(name = "secret_notes", columnDefinition = "TEXT")
    private String secretNotes;
    @Column(name = "ai_persona_prompt", columnDefinition = "TEXT")
    private String aiPersonaPrompt;
    @Column(name = "display_order", nullable = false)
    private Integer displayOrder;

    protected CaseSuspect() {}

    public Long getId() { return id; }
    public Long getCaseId() { return caseId; }
    public Long getSuspectId() { return suspectId; }
    public String getRelationToVictim() { return relationToVictim; }
    public String getPublicAlibi() { return publicAlibi; }
    public String getSecretNotes() { return secretNotes; }
    public String getAiPersonaPrompt() { return aiPersonaPrompt; }
    public Integer getDisplayOrder() { return displayOrder; }
}
