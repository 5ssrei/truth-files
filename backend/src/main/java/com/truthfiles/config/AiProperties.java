package com.truthfiles.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * AI 設定，見 application.yml 的 app.ai。provider：gemini／mock／disabled。
 * Gemini API Key 只從 .env 的 GEMINI_API_KEY 讀取，絕不回傳給 APP、不寫入記錄。
 */
@ConfigurationProperties(prefix = "app.ai")
public record AiProperties(String provider, int timeoutSeconds, int maxRetries, long retryBackoffMillis,
                           int maxMessagesPerSuspect, int maxAnalysesPerCase, int maxMessageLength,
                           int historyWindow, int maxReplyLength, Gemini gemini) {

    public record Gemini(String apiKey, String model, String baseUrl, int thinkingBudget,
                         double temperature, int maxOutputTokens) {

        @Override
        public String toString() { // 避免 API Key 出現在記錄中
            return "Gemini[model=" + model + ", baseUrl=" + baseUrl + ", apiKey=" + (apiKey == null || apiKey.isBlank() ? "(未設定)" : "***") + "]";
        }
    }
}
