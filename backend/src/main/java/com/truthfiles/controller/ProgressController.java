package com.truthfiles.controller;

import com.truthfiles.dto.AccusationResultDto;
import com.truthfiles.dto.AccuseRequest;
import com.truthfiles.dto.EvidenceDto;
import com.truthfiles.dto.HintDto;
import com.truthfiles.dto.HintResponse;
import com.truthfiles.dto.InvestigateRequest;
import com.truthfiles.dto.InvestigateResponse;
import com.truthfiles.dto.ProgressDto;
import com.truthfiles.dto.SolutionRevealDto;
import com.truthfiles.exception.ApiException;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.AccusationService;
import com.truthfiles.service.ProgressService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/progress/{progressId}")
public class ProgressController {

    private final ProgressService progress;
    private final AccusationService accusations;

    public ProgressController(ProgressService progress, AccusationService accusations) {
        this.progress = progress;
        this.accusations = accusations;
    }

    @GetMapping
    public ProgressDto get(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return progress.get(user.id(), progressId);
    }

    @PostMapping("/investigate")
    public InvestigateResponse investigate(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                                           @Valid @RequestBody InvestigateRequest req) {
        return progress.investigate(user.id(), progressId, req.location());
    }

    @GetMapping("/inventory")
    public List<EvidenceDto> inventory(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return progress.inventory(user.id(), progressId);
    }

    @PostMapping("/hint")
    public HintResponse hint(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return progress.hint(user.id(), progressId);
    }

    @GetMapping("/hints")
    public List<HintDto> hints(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return progress.usedHints(user.id(), progressId);
    }

    @GetMapping("/solution")
    public SolutionRevealDto solution(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return accusations.solution(user.id(), progressId);
    }

    @PostMapping("/accuse")
    public AccusationResultDto accuse(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                                      @Valid @RequestBody AccuseRequest req) {
        return accusations.accuse(user.id(), progressId, req);
    }

    /** AI 嫌疑犯對話與證據分析於 Phase 6 實作（需 OpenAI API Key）。 */
    @PostMapping({"/dialogue", "/analyze"})
    public void notYetImplemented() {
        throw new ApiException(HttpStatus.NOT_IMPLEMENTED, "AI 功能尚未開放（Phase 6）");
    }
}
