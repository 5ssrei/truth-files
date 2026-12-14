package com.truthfiles.dto;

public record LeaderboardEntryDto(long rank, Long userId, String displayName, long totalScore, long casesSolved,
                                  long totalHints) {}
