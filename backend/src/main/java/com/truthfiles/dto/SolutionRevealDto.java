package com.truthfiles.dto;

/** 只在玩家破案（SOLVED）後才會出現在回應中。 */
public record SolutionRevealDto(Long murdererCaseSuspectId, String murdererName, String motive, String method,
                                String explanation) {}
