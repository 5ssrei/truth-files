package com.truthfiles.dto;

import java.util.List;

public record InvestigateResponse(String location, List<EvidenceDto> newlyCollected, long totalCollected) {}
