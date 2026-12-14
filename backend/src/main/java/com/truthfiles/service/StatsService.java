package com.truthfiles.service;

import com.truthfiles.dto.TrafficStatsDto;
import com.truthfiles.repository.TrafficStatsRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class StatsService {

    private final TrafficStatsRepository repo;

    public StatsService(TrafficStatsRepository repo) {
        this.repo = repo;
    }

    public TrafficStatsDto traffic() {
        var t = repo.totals();
        return new TrafficStatsDto(t.totalRows(), t.earliest(), t.latest(), repo.byYear(), repo.byCounty(),
                repo.byHour(), repo.topCauses(10));
    }
}
