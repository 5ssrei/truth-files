package com.truthfiles.service;

import com.truthfiles.ai.AiClient;
import com.truthfiles.ai.AiMessage;
import com.truthfiles.ai.AiOutputGuard;
import com.truthfiles.ai.AiReply;
import com.truthfiles.ai.AiUnavailableException;
import com.truthfiles.ai.TraditionalChinese;
import com.truthfiles.exception.ApiException;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

/**
 * 呼叫 AI 並驗證輸出：違規時帶著修正說明重新生成一次，仍違規就改用安全的固定回覆。
 * AI 無法使用時回 503，不扣次數、不寫入任何紀錄。
 */
@Component
public class AiGateway {

    private static final Logger log = LoggerFactory.getLogger(AiGateway.class);
    static final int MAX_GENERATIONS = 2;

    /** 一次生成的結果。flags 為被擋下的原因（僅寫入後端紀錄）。 */
    public record Result(String text, int tokensUsed, boolean fallback, List<String> flags) {}

    private final AiClient client;

    public AiGateway(AiClient client) {
        this.client = client;
    }

    public Result generate(String purpose, String systemPrompt, List<AiMessage> conversation,
                           AiOutputGuard.Context guard, int maxChars, String fallbackText) {
        List<AiMessage> convo = new ArrayList<>(conversation);
        List<String> flags = new ArrayList<>();
        int tokens = 0;
        for (int i = 0; i < MAX_GENERATIONS; i++) {
            AiReply reply;
            try {
                reply = client.generate(systemPrompt, convo);
            } catch (AiUnavailableException e) {
                log.warn("AI 無法使用（{}）：{}", purpose, e.getMessage());
                throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "AI 暫時無法使用，請稍後再試");
            }
            if (reply.tokensUsed() != null) tokens += reply.tokensUsed();
            reply = new AiReply(TraditionalChinese.convert(reply.text()), reply.tokensUsed());
            Optional<String> violation = AiOutputGuard.check(reply.text(), guard);
            if (violation.isEmpty()) {
                log.info("AI {} 完成：tokens={}, 重新生成={}", purpose, tokens, i);
                return new Result(AiOutputGuard.clip(reply.text(), maxChars), tokens, false, flags);
            }
            String blocked = reply.text() == null ? "" : reply.text().strip();
            flags.add(violation.get() + "【" + (blocked.length() > 120 ? blocked.substring(0, 120) + "…" : blocked) + "】");
            log.warn("AI {} 輸出被擋下：{}", purpose, violation.get());
            // 讓模型知道哪裡違規，再試一次（不把違規內容回傳給玩家）
            convo.add(AiMessage.model(reply.text() == null ? "" : reply.text()));
            convo.add(AiMessage.user("（系統提醒：上一個回答違反規則——" + violation.get()
                    + "。請完全遵守規則，重新回答偵探的上一個問題，不要提到這則提醒。）"));
        }
        log.info("AI {} 改用固定回覆：tokens={}", purpose, tokens);
        return new Result(fallbackText, tokens, true, flags);
    }
}
