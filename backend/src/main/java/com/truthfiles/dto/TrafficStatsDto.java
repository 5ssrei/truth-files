package com.truthfiles.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** 公開交通事故資料統計（背景分析用，非命案資料）。 */
public record TrafficStatsDto(long totalRows, LocalDateTime earliest, LocalDateTime latest,
                              List<YearClass> byYear, List<County> byCounty, List<Hour> byHour,
                              List<Cause> topCauses) {

    public record YearClass(int year, String accidentClass, long accidents, long deaths, long injuries) {}

    public record County(String county, long accidents, BigDecimal avgCasualty) {}

    public record Hour(int hour, long accidents) {}

    public record Cause(String cause, long accidents) {}
}
