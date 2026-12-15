package com.truthfiles.ai;

import java.util.List;

/** 未啟用 AI（AI_PROVIDER=disabled 或缺少 API Key）時使用。 */
public class DisabledAiClient implements AiClient {
    private final String reason;

    public DisabledAiClient(String reason) { this.reason = reason; }

    @Override
    public AiReply generate(String systemPrompt, List<AiMessage> conversation) {
        throw new AiUnavailableException(reason);
    }
}
