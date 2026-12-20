package com.truthfiles.controller;

import com.truthfiles.dto.BoardLinkDto;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.BoardLinkService;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/** 線索牆紅線。 */
@RestController
@RequestMapping("/api/progress/{progressId}/board-links")
public class BoardLinkController {

    private final BoardLinkService links;

    public BoardLinkController(BoardLinkService links) {
        this.links = links;
    }

    @GetMapping
    public List<BoardLinkDto> list(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId) {
        return links.list(user.id(), progressId);
    }

    @PutMapping("/{caseEvidenceId}/{caseSuspectId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void add(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                    @PathVariable Long caseEvidenceId, @PathVariable Long caseSuspectId) {
        links.add(user.id(), progressId, caseEvidenceId, caseSuspectId);
    }

    @DeleteMapping("/{caseEvidenceId}/{caseSuspectId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void remove(@AuthenticationPrincipal AuthUser user, @PathVariable Long progressId,
                       @PathVariable Long caseEvidenceId, @PathVariable Long caseSuspectId) {
        links.remove(user.id(), progressId, caseEvidenceId, caseSuspectId);
    }
}
