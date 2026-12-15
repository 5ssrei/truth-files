package com.truthfiles.dto;

/** dataChecks：本案的警政資料庫查證任務數；大於 0 時，全部完成才能指認（APP 會在開始前說明規則）。 */
public record CaseDetailDto(Long caseId, String caseCode, String title, String summary, String background,
                            String location, Integer difficulty, Integer maxScore, int dataChecks) {}
