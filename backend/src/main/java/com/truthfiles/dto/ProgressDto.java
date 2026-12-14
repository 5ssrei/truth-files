package com.truthfiles.dto;

import com.truthfiles.entity.ProgressStatus;
import java.time.LocalDateTime;

public record ProgressDto(Long progressId, Long caseId, ProgressStatus status, int score, int hintsUsed,
                          int attempts, int attemptsLeft, LocalDateTime startedAt, LocalDateTime completedAt) {}
