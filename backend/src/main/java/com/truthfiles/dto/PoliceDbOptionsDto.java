package com.truthfiles.dto;

import java.util.List;

/** 警政資料庫的篩選選項（文字類依件數由多到少）、分組維度、遮蔽門檻與資料來源聲明。 */
public record PoliceDbOptionsDto(List<Integer> years, List<String> accidentClasses, List<String> counties,
                                 List<String> weathers, List<String> roadTypes, List<String> accidentTypes,
                                 List<String> primaryCauses, List<GroupByOption> groupBys, int minCell,
                                 List<TrafficStatsDto.Source> sources) {

    public record GroupByOption(String value, String label) {}
}
