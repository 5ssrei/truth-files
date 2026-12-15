package com.truthfiles.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/** AI 證據分析：選 2～3 件已取得的證據。 */
public record AnalyzeRequest(@NotNull @Size(min = 2, max = 3) List<@NotNull Long> caseEvidenceIds) {}
