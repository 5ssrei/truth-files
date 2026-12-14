package com.truthfiles.dto;

import com.truthfiles.entity.ProgressStatus;

/** solution 僅在 status = SOLVED 時有值，其餘情況為 null。 */
public record AccusationResultDto(boolean correct, int scoreAwarded, ProgressStatus status, int attempts,
                                  int attemptsLeft, SolutionRevealDto solution) {}
