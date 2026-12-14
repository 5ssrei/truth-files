package com.truthfiles.service;

import com.truthfiles.dto.AuthResponse;
import com.truthfiles.dto.LoginRequest;
import com.truthfiles.dto.RegisterRequest;
import com.truthfiles.entity.User;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.UserRepository;
import com.truthfiles.security.JwtService;
import java.time.LocalDateTime;
import java.util.Locale;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private final UserRepository users;
    private final PasswordEncoder encoder;
    private final JwtService jwt;

    public AuthService(UserRepository users, PasswordEncoder encoder, JwtService jwt) {
        this.users = users;
        this.encoder = encoder;
        this.jwt = jwt;
    }

    @Transactional
    public AuthResponse register(RegisterRequest req) {
        String email = req.email().trim().toLowerCase(Locale.ROOT);
        if (users.existsByUsername(req.username())) throw ApiException.conflict("帳號已被使用");
        if (users.existsByEmail(email)) throw ApiException.conflict("Email 已被使用");
        User user = users.save(new User(req.username(), email, encoder.encode(req.password()),
                req.displayName().trim()));
        return toResponse(user);
    }

    @Transactional
    public AuthResponse login(LoginRequest req) {
        String id = req.username().trim();
        User user = (id.contains("@") ? users.findByEmail(id.toLowerCase(Locale.ROOT)) : users.findByUsername(id))
                .filter(u -> encoder.matches(req.password(), u.getPasswordHash()))
                .orElseThrow(() -> ApiException.unauthorized("帳號或密碼錯誤"));
        user.setLastLoginAt(LocalDateTime.now());
        return toResponse(user);
    }

    private AuthResponse toResponse(User u) {
        return new AuthResponse(jwt.createToken(u), u.getId(), u.getUsername(), u.getDisplayName(), u.getRole().name());
    }
}
