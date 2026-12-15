package com.truthfiles.ai;

import com.truthfiles.config.AiProperties;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.HttpServerErrorException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Google Gemini（generateContent REST API）。429／5xx／逾時會重試，其餘錯誤直接失敗。
 * API Key 放在 x-goog-api-key 標頭，不放網址，也不寫入任何記錄。
 */
public class GeminiClient implements AiClient {

    private static final Logger log = LoggerFactory.getLogger(GeminiClient.class);
    private static final JsonMapper JSON = JsonMapper.builder().build();

    private final RestClient http;
    private final AiProperties.Gemini cfg;
    private final int maxRetries;
    private final long backoffMillis;

    public GeminiClient(RestClient.Builder builder, AiProperties props) {
        this.cfg = props.gemini();
        this.maxRetries = Math.max(0, props.maxRetries());
        this.backoffMillis = Math.max(0, props.retryBackoffMillis());
        this.http = builder.baseUrl(cfg.baseUrl()).build();
    }

    @Override
    public AiReply generate(String systemPrompt, List<AiMessage> conversation) {
        String body = JSON.writeValueAsString(requestBody(systemPrompt, conversation));
        RuntimeException last = null;
        for (int attempt = 0; attempt <= maxRetries; attempt++) {
            if (attempt > 0) sleep(backoffMillis * (1L << (attempt - 1)));
            try {
                String res = http.post()
                        .uri("/models/{model}:generateContent", cfg.model())
                        .header("x-goog-api-key", cfg.apiKey())
                        .contentType(MediaType.APPLICATION_JSON)
                        .body(body)
                        .retrieve()
                        .body(String.class);
                return parse(res);
            } catch (HttpClientErrorException e) {
                if (e.getStatusCode().value() != 429) {
                    // 400／401／403／404：設定錯誤（Key 無效、模型名稱錯誤），重試也沒用
                    throw new AiUnavailableException("Gemini 拒絕請求：HTTP " + e.getStatusCode().value() + " " + errorMessage(e));
                }
                last = e;
                log.warn("Gemini 429（用量限制），第 {} 次嘗試", attempt + 1);
            } catch (HttpServerErrorException e) {
                last = e;
                log.warn("Gemini HTTP {}，第 {} 次嘗試", e.getStatusCode().value(), attempt + 1);
            } catch (ResourceAccessException e) {
                last = e;
                log.warn("Gemini 連線失敗或逾時，第 {} 次嘗試", attempt + 1);
            } catch (RestClientException e) {
                throw new AiUnavailableException("Gemini 回應無法處理", e);
            }
        }
        throw new AiUnavailableException("Gemini 重試 " + maxRetries + " 次後仍失敗", last);
    }

    Map<String, Object> requestBody(String systemPrompt, List<AiMessage> conversation) {
        List<Map<String, Object>> contents = new ArrayList<>();
        for (AiMessage m : conversation) {
            contents.add(Map.of(
                    "role", m.role() == AiMessage.Role.USER ? "user" : "model",
                    "parts", List.of(Map.of("text", m.text()))));
        }
        Map<String, Object> generation = new LinkedHashMap<>();
        generation.put("temperature", cfg.temperature());
        generation.put("maxOutputTokens", cfg.maxOutputTokens());
        if (cfg.thinkingBudget() >= 0) generation.put("thinkingConfig", Map.of("thinkingBudget", cfg.thinkingBudget()));

        Map<String, Object> body = new LinkedHashMap<>();
        body.put("systemInstruction", Map.of("parts", List.of(Map.of("text", systemPrompt))));
        body.put("contents", contents);
        body.put("generationConfig", generation);
        return body;
    }

    /** 取第一個候選回覆的文字（略過 thought 部分）；被安全機制擋下時回傳空字串，由上層處理。 */
    static AiReply parse(String json) {
        JsonNode root = JSON.readTree(json == null ? "{}" : json);
        StringBuilder text = new StringBuilder();
        for (JsonNode part : root.path("candidates").path(0).path("content").path("parts")) {
            if (part.path("thought").asBoolean(false)) continue;
            text.append(part.path("text").asString(""));
        }
        JsonNode total = root.path("usageMetadata").path("totalTokenCount");
        Integer tokens = total.isNumber() ? total.asInt() : null;
        return new AiReply(text.toString().trim(), tokens);
    }

    /** 取出 Google 回傳的錯誤說明（只寫入伺服器記錄），並遮蔽 API Key。 */
    private String errorMessage(HttpClientErrorException e) {
        try {
            String msg = JSON.readTree(e.getResponseBodyAsString()).path("error").path("message").asString("");
            if (cfg.apiKey() != null && !cfg.apiKey().isBlank()) msg = msg.replace(cfg.apiKey(), "***");
            return msg.length() > 200 ? msg.substring(0, 200) + "…" : msg;
        } catch (RuntimeException ignored) {
            return "";
        }
    }

    private static void sleep(long millis) {
        if (millis <= 0) return;
        try {
            Thread.sleep(millis);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new AiUnavailableException("中斷");
        }
    }
}
