package com.truthfiles.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record AccuseRequest(@NotNull Long caseSuspectId, @Size(max = 1000) String reasoning) {}
