package com.truthfiles.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record DataCheckAnswerRequest(@NotBlank @Size(max = 120) String answer) {}
