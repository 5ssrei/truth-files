package com.truthfiles.controller;

import com.truthfiles.dto.PoliceDbOptionsDto;
import com.truthfiles.dto.PoliceDbQueryRequest;
import com.truthfiles.dto.PoliceDbResultDto;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.PoliceDbService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 遊戲內的「警政資料庫」：公開交通事故資料的條件統計（需登入，只回傳彙總數字）。 */
@RestController
@RequestMapping("/api/police-db")
public class PoliceDbController {

    private final PoliceDbService policeDb;

    public PoliceDbController(PoliceDbService policeDb) {
        this.policeDb = policeDb;
    }

    @GetMapping("/options")
    public PoliceDbOptionsDto options() {
        return policeDb.options();
    }

    @PostMapping("/query")
    public PoliceDbResultDto query(@AuthenticationPrincipal AuthUser user, @RequestBody PoliceDbQueryRequest req) {
        return policeDb.query(user.id(), req);
    }
}
