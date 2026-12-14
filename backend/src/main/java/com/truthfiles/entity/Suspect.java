package com.truthfiles.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "suspects")
public class Suspect {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "suspect_id")
    private Long id;
    private String name;
    private Integer age;
    private String occupation;
    private String personality;
    @Column(name = "public_profile")
    private String publicProfile;
    @Column(name = "avatar_url")
    private String avatarUrl;

    protected Suspect() {}

    public Long getId() { return id; }
    public String getName() { return name; }
    public Integer getAge() { return age; }
    public String getOccupation() { return occupation; }
    public String getPersonality() { return personality; }
    public String getPublicProfile() { return publicProfile; }
    public String getAvatarUrl() { return avatarUrl; }
}
