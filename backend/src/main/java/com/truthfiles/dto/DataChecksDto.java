package com.truthfiles.dto;

import java.util.List;

/** 本案的查證任務清單與完成數；全部完成才能指認。 */
public record DataChecksDto(List<DataCheckDto> checks, int completed, int total,
                            List<TrafficStatsDto.Source> sources) {}
