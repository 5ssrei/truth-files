package com.truthfiles.dto;

import java.util.List;

public record AnalysisResponse(List<Long> caseEvidenceIds, String analysis, int analysesLeft) {}
