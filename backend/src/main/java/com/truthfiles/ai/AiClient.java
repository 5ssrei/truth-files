package com.truthfiles.ai;

import java.util.List;

/** AI 供應商介面。實作需自行處理逾時與重試，最終失敗時丟出 {@link AiUnavailableException}。 */
public interface AiClient {
    AiReply generate(String systemPrompt, List<AiMessage> conversation);
}
