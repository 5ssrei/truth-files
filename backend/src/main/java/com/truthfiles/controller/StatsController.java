package com.truthfiles.controller;

import com.truthfiles.dto.TrafficStatsDto;
import com.truthfiles.service.StatsService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class StatsController {

    private final StatsService stats;

    public StatsController(StatsService stats) {
        this.stats = stats;
    }

    @GetMapping("/api/stats/traffic")
    public TrafficStatsDto traffic() {
        return stats.traffic();
    }
}
