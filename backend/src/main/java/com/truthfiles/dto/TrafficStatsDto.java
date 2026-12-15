package com.truthfiles.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** 公開交通事故資料統計（背景分析用，非命案資料）。 */
public record TrafficStatsDto(long totalRows, LocalDateTime earliest, LocalDateTime latest,
                              List<YearClass> byYear, List<County> byCounty, List<Hour> byHour,
                              List<Cause> topCauses, List<Source> sources, LocalDateTime computedAt) {

    /**
     * 資料來源與授權。依政府資料開放授權條款第三條第二款，顯示這些統計時必須附上 attribution（顯名聲明）。
     */
    public record Source(String datasetName, String agency, String sourceUrl, String licenseName, String licenseUrl,
                         List<String> attribution) {}

    public record YearClass(int year, String accidentClass, long accidents, long deaths, long injuries) {}

    public record County(String county, long accidents, BigDecimal avgCasualty) {}

    public record Hour(int hour, long accidents) {}

    public record Cause(String cause, long accidents) {}
}
