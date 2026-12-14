package com.truthfiles.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "clues")
public class Clue {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "clue_id")
    private Long id;
    @Column(nullable = false)
    private String content;
    @Column(name = "clue_type", nullable = false)
    private String clueType;

    protected Clue() {}

    public Long getId() { return id; }
    public String getContent() { return content; }
    public String getClueType() { return clueType; }
}
