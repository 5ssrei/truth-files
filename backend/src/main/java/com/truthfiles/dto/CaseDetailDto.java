package com.truthfiles.dto;

public record CaseDetailDto(Long caseId, String caseCode, String title, String summary, String background,
                            String location, Integer difficulty, Integer maxScore) {}
