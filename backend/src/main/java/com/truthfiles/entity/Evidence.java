package com.truthfiles.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "evidence")
public class Evidence {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "evidence_id")
    private Long id;
    @Column(nullable = false)
    private String name;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private EvidenceCategory category;
    @Column(nullable = false)
    private String description;
    @Column(name = "image_url")
    private String imageUrl;

    protected Evidence() {}

    public Long getId() { return id; }
    public String getName() { return name; }
    public EvidenceCategory getCategory() { return category; }
    public String getDescription() { return description; }
    public String getImageUrl() { return imageUrl; }
}
