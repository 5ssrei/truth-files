package com.truthfiles.dto;

import com.truthfiles.entity.EvidenceCategory;
import java.time.LocalDateTime;

/** 玩家已取得的證據。刻意不含 isKeyEvidence、isRedHerring、points。 */
public record EvidenceDto(Long caseEvidenceId, String name, EvidenceCategory category, String description,
                          String imageUrl, String foundLocation, LocalDateTime collectedAt) {}
