package com.truthfiles.ai;

/** 組 prompt 與驗證輸出用的證據文字（僅後端使用，不是 API 回應）。 */
public record EvidenceFact(Long caseEvidenceId, String name, String description) {}
