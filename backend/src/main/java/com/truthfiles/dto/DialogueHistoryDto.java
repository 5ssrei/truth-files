package com.truthfiles.dto;

import java.util.List;

public record DialogueHistoryDto(Long caseSuspectId, List<DialogueMessageDto> messages, int questionsLeft) {}
