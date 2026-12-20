package com.truthfiles.dto;

/** 線索牆上的一條紅線：玩家自己把已取得的證據連到嫌疑犯（不代表正確答案，也不影響計分）。 */
public record BoardLinkDto(Long caseEvidenceId, Long caseSuspectId) {}
