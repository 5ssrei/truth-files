package com.truthfiles.dto;

public record DialogueResponse(DialogueMessageDto question, DialogueMessageDto reply, int questionsLeft) {}
