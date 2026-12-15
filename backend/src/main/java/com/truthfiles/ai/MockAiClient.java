package com.truthfiles.ai;

import java.util.List;

/** 離線模式（AI_PROVIDER=mock）：不連外、不花費，回覆固定句子，方便測試畫面。 */
public class MockAiClient implements AiClient {

    @Override
    public AiReply generate(String systemPrompt, List<AiMessage> conversation) {
        if (systemPrompt.contains(PromptBuilder.ANALYSIS_MARKER)) {
            return new AiReply("（離線模式）請比對這些證據上的時間與地點，看看哪些說法彼此衝突。", 0);
        }
        return new AiReply("（離線模式）……那天晚上的事，我已經跟警察說過了。", 0);
    }
}
