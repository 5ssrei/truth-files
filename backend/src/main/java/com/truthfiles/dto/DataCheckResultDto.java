package com.truthfiles.dto;

/**
 * 查證結果。答錯時不透露正確答案；答對時 solvedAnswer 為即時算出的數字，
 * unlockedEvidence 為這次新解鎖的證據（已解鎖過則為 null）。
 */
public record DataCheckResultDto(boolean correct, boolean alreadySolved, int attempts, String solvedAnswer,
                                 EvidenceDto unlockedEvidence, int completed, int total, String message) {}
