package com.truthfiles.dto;

import com.truthfiles.entity.ProgressStatus;
import java.time.LocalDateTime;

public record GameRecordDto(Long progressId, Long caseId, String caseTitle, ProgressStatus status, int score,
                            int attempts, int hintsUsed, LocalDateTime startedAt, LocalDateTime completedAt) {}
