package com.truthfiles.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/** 計分參數，見 application.yml 的 app.game。 */
@ConfigurationProperties(prefix = "app.game")
public record GameProperties(int baseScore, int hintPenalty, int wrongAccusationPenalty, int maxAttempts) {}
