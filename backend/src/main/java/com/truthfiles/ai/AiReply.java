package com.truthfiles.ai;

/** AI 回覆；tokensUsed 可能為 null（供應商未回報時）。 */
public record AiReply(String text, Integer tokensUsed) {}
