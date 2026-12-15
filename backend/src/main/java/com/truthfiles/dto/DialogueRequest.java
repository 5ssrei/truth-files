package com.truthfiles.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 審問嫌疑犯：presentedEvidenceId 為可選，必須是玩家已取得的證據。 */
public record DialogueRequest(@NotNull Long caseSuspectId,
                              @NotBlank @Size(max = 200) String message,
                              Long presentedEvidenceId) {}
