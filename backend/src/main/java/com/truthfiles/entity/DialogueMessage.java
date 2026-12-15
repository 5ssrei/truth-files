package com.truthfiles.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "dialogue_messages")
public class DialogueMessage {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "message_id")
    private Long id;
    @Column(name = "session_id", nullable = false)
    private Long sessionId;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private DialogueSender sender;
    @Column(nullable = false, columnDefinition = "TEXT")
    private String content;
    @Column(name = "tokens_used")
    private Integer tokensUsed;
    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    protected DialogueMessage() {}

    public DialogueMessage(Long sessionId, DialogueSender sender, String content, Integer tokensUsed) {
        this.sessionId = sessionId;
        this.sender = sender;
        this.content = content;
        this.tokensUsed = tokensUsed;
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Long getSessionId() { return sessionId; }
    public DialogueSender getSender() { return sender; }
    public String getContent() { return content; }
    public Integer getTokensUsed() { return tokensUsed; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
