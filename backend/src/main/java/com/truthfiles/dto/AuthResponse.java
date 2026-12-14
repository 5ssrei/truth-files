package com.truthfiles.dto;

public record AuthResponse(String token, Long userId, String username, String displayName, String role) {}
