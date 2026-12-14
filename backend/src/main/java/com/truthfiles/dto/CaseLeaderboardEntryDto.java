package com.truthfiles.dto;

import java.time.LocalDateTime;

public record CaseLeaderboardEntryDto(long rank, String displayName, int score, int hintsUsed,
                                      LocalDateTime completedAt) {}
