package com.truthfiles.dto;

import java.time.LocalDateTime;

/** sender：PLAYER 或 SUSPECT（後端內部的 SYSTEM 紀錄不回傳）。 */
public record DialogueMessageDto(Long messageId, String sender, String content, LocalDateTime createdAt) {}
