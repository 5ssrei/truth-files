package com.truthfiles.dto;

/** 公開的嫌疑犯資訊。刻意不含 secretNotes、aiPersonaPrompt。 */
public record SuspectDto(Long caseSuspectId, String name, Integer age, String occupation, String personality,
                         String publicProfile, String avatarUrl, String relationToVictim, String publicAlibi) {}
