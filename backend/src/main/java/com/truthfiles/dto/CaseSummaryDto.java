package com.truthfiles.dto;

public record CaseSummaryDto(Long caseId, String caseCode, String title, String summary,
                             String location, Integer difficulty, Integer maxScore) {}
