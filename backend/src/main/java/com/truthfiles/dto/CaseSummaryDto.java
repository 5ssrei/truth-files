package com.truthfiles.dto;

import com.truthfiles.entity.CaseStatus;

/** status：PUBLISHED 可遊玩；LOCKED 為封存檔案，location 與 maxScore 一律為 null。 */
public record CaseSummaryDto(Long caseId, String caseCode, String title, String summary,
                             String location, Integer difficulty, Integer maxScore, CaseStatus status) {}
