package com.truthfiles.dto;

import jakarta.validation.constraints.NotBlank;

/** username 欄位可填帳號或 Email。 */
public record LoginRequest(@NotBlank String username, @NotBlank String password) {}
