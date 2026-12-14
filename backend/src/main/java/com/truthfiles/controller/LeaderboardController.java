package com.truthfiles.controller;

import com.truthfiles.service.LeaderboardService;
import java.util.List;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/leaderboard")
public class LeaderboardController {

    private final LeaderboardService service;

    public LeaderboardController(LeaderboardService service) {
        this.service = service;
    }

    /** 不帶 caseId 為全站總分排行；帶 caseId 為單一案件排行。 */
    @GetMapping
    public List<?> leaderboard(@RequestParam(required = false) Long caseId,
                               @RequestParam(defaultValue = "50") int limit) {
        return caseId == null ? service.global(limit) : service.forCase(caseId, limit);
    }
}
