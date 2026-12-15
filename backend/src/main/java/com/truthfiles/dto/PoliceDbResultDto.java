package com.truthfiles.dto;

import com.truthfiles.policedb.Dimension;
import java.math.BigDecimal;
import java.util.List;

/**
 * 警政資料庫查詢結果：只有統計數字，沒有任何單一事故的地點、時間或編號。
 * 件數 1 到 minCell−1 時 suppressed＝true，accidents／deaths／injuries／sharePercent 為 null，
 * 畫面顯示「少於 minCell 件」。sources 為資料來源與顯名聲明，顯示結果時必須一併顯示。
 */
public record PoliceDbResultDto(String description, Long accidents, Long deaths, Long injuries, boolean suppressed,
                                BigDecimal sharePercent, String shareBase, Dimension groupBy, String groupByLabel,
                                List<Group> groups, int totalGroups, boolean groupsTruncated, int minCell,
                                List<TrafficStatsDto.Source> sources) {

    public record Group(String label, Long accidents, Long deaths, Long injuries, boolean suppressed,
                        BigDecimal sharePercent) {}
}
