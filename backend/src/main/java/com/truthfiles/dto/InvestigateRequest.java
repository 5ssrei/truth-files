package com.truthfiles.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record InvestigateRequest(@NotBlank @Size(max = 100) String location) {}
