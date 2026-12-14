package com.truthfiles.controller;

import com.truthfiles.dto.MeDto;
import com.truthfiles.security.AuthUser;
import com.truthfiles.service.UserService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class MeController {

    private final UserService users;

    public MeController(UserService users) {
        this.users = users;
    }

    @GetMapping("/api/me")
    public MeDto me(@AuthenticationPrincipal AuthUser user) {
        return users.me(user.id());
    }
}
