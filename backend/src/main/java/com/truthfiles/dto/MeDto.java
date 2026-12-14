package com.truthfiles.dto;

import java.time.LocalDateTime;
import java.util.List;

public record MeDto(Long userId, String username, String email, String displayName, String role,
                    LocalDateTime createdAt, List<GameRecordDto> records) {}
