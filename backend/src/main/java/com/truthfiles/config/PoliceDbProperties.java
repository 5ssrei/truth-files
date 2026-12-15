package com.truthfiles.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 警政資料庫設定（application.yml 的 app.police-db）。
 *
 * @param maxQueriesPerMinute 每位玩家每分鐘最多查詢次數
 * @param minCell             少於這個件數只顯示「少於 N 件」（避免指向單一真實事故）
 * @param maxGroups           分組結果最多回傳幾組
 * @param warmUp              啟動後先在背景載入統計資料
 */
@ConfigurationProperties(prefix = "app.police-db")
public record PoliceDbProperties(int maxQueriesPerMinute, int minCell, int maxGroups, boolean warmUp) {}
