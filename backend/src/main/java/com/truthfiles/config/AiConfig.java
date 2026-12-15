package com.truthfiles.config;

import com.truthfiles.ai.AiClient;
import com.truthfiles.ai.DisabledAiClient;
import com.truthfiles.ai.GeminiClient;
import com.truthfiles.ai.MockAiClient;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.Locale;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

@Configuration
public class AiConfig {

    private static final Logger log = LoggerFactory.getLogger(AiConfig.class);

    @Bean
    public AiClient aiClient(AiProperties props) {
        String provider = props.provider() == null ? "disabled" : props.provider().trim().toLowerCase(Locale.ROOT);
        switch (provider) {
            case "gemini" -> {
                if (props.gemini() == null || props.gemini().apiKey() == null || props.gemini().apiKey().isBlank()) {
                    log.warn("AI_PROVIDER=gemini 但未設定 GEMINI_API_KEY，AI 功能停用");
                    return new DisabledAiClient("未設定 GEMINI_API_KEY");
                }
                Duration timeout = Duration.ofSeconds(Math.max(1, props.timeoutSeconds()));
                JdkClientHttpRequestFactory factory = new JdkClientHttpRequestFactory(
                        HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build());
                factory.setReadTimeout(timeout);
                log.info("AI 供應商：Gemini，模型 {}", props.gemini().model());
                return new GeminiClient(RestClient.builder().requestFactory(factory), props);
            }
            case "mock" -> {
                log.info("AI 供應商：mock（離線固定回覆）");
                return new MockAiClient();
            }
            default -> {
                log.info("AI 功能停用（AI_PROVIDER={}）", provider);
                return new DisabledAiClient("AI 功能未啟用");
            }
        }
    }
}
