package com.truthfiles.security;

/** 已驗證的使用者（JWT 解析結果），作為 Spring Security principal。 */
public record AuthUser(Long id, String username, String role) {}
