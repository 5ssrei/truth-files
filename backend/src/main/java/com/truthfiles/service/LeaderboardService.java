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
    private final CaseService cases;

    public LeaderboardService(LeaderboardRepository repo, CaseService cases) {
        this.repo = repo;
        this.cases = cases;
    }

    public List<LeaderboardEntryDto> global(int limit) {
        return repo.global(clamp(limit));
    }

    public List<CaseLeaderboardEntryDto> forCase(long caseId, int limit) {
        cases.rejectLocked(caseId);
        return repo.forCase(caseId, clamp(limit));
    }

    static int clamp(int limit) {
        return Math.max(1, Math.min(100, limit));
    }
}
