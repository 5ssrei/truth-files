package com.truthfiles.controller;

import com.truthfiles.dto.CaseDetailDto;
import com.truthfiles.dto.CaseSummaryDto;
import com.truthfiles.dto.LocationDto;
import com.truthfiles.dto.ProgressDto;
import com.truthfiles.dto.SuspectDto;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.CaseService;
import com.truthfiles.service.ProgressService;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/cases")
public class CaseController {

    private final CaseService cases;
    private final ProgressService progress;

    public CaseController(CaseService cases, ProgressService progress) {
        this.cases = cases;
        this.progress = progress;
    }

    @GetMapping
    public List<CaseSummaryDto> list() {
        return cases.listPublished();
    }

    @GetMapping("/{caseId}")
    public CaseDetailDto detail(@PathVariable Long caseId) {
        return cases.detail(caseId);
    }

    @GetMapping("/{caseId}/suspects")
    public List<SuspectDto> suspects(@PathVariable Long caseId) {
        return cases.suspects(caseId);
    }

    /** 可調查的地點與證據數量（不含證據內容，需到現場調查才會取得）。 */
    @GetMapping("/{caseId}/evidence")
    public List<LocationDto> locations(@PathVariable Long caseId) {
        return cases.locations(caseId);
    }

    @PostMapping("/{caseId}/start")
    public ProgressDto start(@AuthenticationPrincipal AuthUser user, @PathVariable Long caseId) {
        return progress.start(user.id(), caseId);
    }
}
