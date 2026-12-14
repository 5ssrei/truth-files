package com.truthfiles.dto;

public record HintResponse(String content, Integer hintLevel, int hintsUsed, int scorePenaltyPerHint) {}
