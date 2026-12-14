package com.truthfiles.service;

import com.truthfiles.dto.CaseLeaderboardEntryDto;
import com.truthfiles.dto.LeaderboardEntryDto;
import com.truthfiles.repository.LeaderboardRepository;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class LeaderboardService {

    private final LeaderboardRepository repo;

    public LeaderboardService(LeaderboardRepository repo) {
        this.repo = repo;
    }

    public List<LeaderboardEntryDto> global(int limit) {
        return repo.global(clamp(limit));
    }

    public List<CaseLeaderboardEntryDto> forCase(long caseId, int limit) {
        return repo.forCase(caseId, clamp(limit));
    }

    static int clamp(int limit) {
        return Math.max(1, Math.min(100, limit));
    }
}
