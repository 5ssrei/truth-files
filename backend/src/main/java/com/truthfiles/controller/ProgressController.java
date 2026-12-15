package com.truthfiles.controller;

import com.truthfiles.dto.AccusationResultDto;
import com.truthfiles.dto.AccuseRequest;
import com.truthfiles.dto.AnalysisResponse;
import com.truthfiles.dto.AnalyzeRequest;
import com.truthfiles.dto.DialogueHistoryDto;
import com.truthfiles.dto.DialogueRequest;
import com.truthfiles.dto.DialogueResponse;
import com.truthfiles.dto.EvidenceDto;
import com.truthfiles.dto.HintDto;
import com.truthfiles.dto.HintResponse;
import com.truthfiles.dto.InvestigateRequest;
import com.truthfiles.dto.InvestigateResponse;
import com.truthfiles.dto.ProgressDto;
import com.truthfiles.dto.SolutionRevealDto;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.AccusationService;
import com.truthfiles.service.AnalysisService;
import com.truthfiles.service.DialogueService;
import com.truthfiles.service.ProgressService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/progress/{progressId}")
public class ProgressController {

    private final ProgressService progress;
    private final AccusationService accusations;
    private final DialogueService dialogue;
    private final AnalysisService analysis;

    public ProgressController(ProgressService progress, AccusationService accusations, DialogueService dialogue,
                              AnalysisService analysis) {
        this.progress = progress;
        this.accusations = accusations;
        this.dialogue = dialogue;
        this.analysis = analysis;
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

    /** AI 審問嫌疑犯（可同時出示一件已取得的證據）。 */
    @PostMapping("/dialogue")
    public DialogueResponse talk(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                                 @Valid @RequestBody DialogueRequest req) {
        return dialogue.talk(user.id(), progressId, req);
    }

    @GetMapping("/dialogue/{caseSuspectId}")
    public DialogueHistoryDto dialogueHistory(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                                              @PathVariable Long caseSuspectId) {
        return dialogue.history(user.id(), progressId, caseSuspectId);
    }

    /** AI 證據分析（2～3 件已取得的證據，不扣分，有次數上限）。 */
    @PostMapping("/analyze")
    public AnalysisResponse analyze(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                                    @Valid @RequestBody AnalyzeRequest req) {
        return analysis.analyze(user.id(), progressId, req);
    }

    @GetMapping("/analyze")
    public java.util.Map<String, Integer> analysesLeft(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return java.util.Map.of("analysesLeft", analysis.analysesLeft(user.id(), progressId));
    }
}
