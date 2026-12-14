package com.truthfiles.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.truthfiles.config.JwtProperties;
import com.truthfiles.entity.User;
import java.lang.reflect.Field;
import org.junit.jupiter.api.Test;

class JwtServiceTest {

    private static final String SECRET = "unit-test-secret-unit-test-secret-0123456789";

    @Test
    void tokenRoundTrip() throws Exception {
        JwtService jwt = new JwtService(new JwtProperties(SECRET, 60));
        String token = jwt.createToken(user(42L, "holmes"));
        AuthUser parsed = jwt.parse(token).orElseThrow();
        assertThat(parsed.id()).isEqualTo(42L);
        assertThat(parsed.username()).isEqualTo("holmes");
        assertThat(parsed.role()).isEqualTo("PLAYER");
    }

    @Test
    void rejectsTokenSignedWithOtherKey() throws Exception {
        JwtService a = new JwtService(new JwtProperties(SECRET, 60));
        JwtService b = new JwtService(new JwtProperties(SECRET + "-other", 60));
        assertThat(b.parse(a.createToken(user(1L, "x")))).isEmpty();
    }

    @Test
    void rejectsGarbageAndTamperedTokens() throws Exception {
        JwtService jwt = new JwtService(new JwtProperties(SECRET, 60));
        assertThat(jwt.parse("not-a-jwt")).isEmpty();
        String token = jwt.createToken(user(1L, "x"));
        assertThat(jwt.parse(token.substring(0, token.length() - 2) + "xx")).isEmpty();
    }

    @Test
    void refusesShortSecret() {
        assertThatThrownBy(() -> new JwtService(new JwtProperties("short", 60)))
                .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> new JwtService(new JwtProperties(null, 60)))
                .isInstanceOf(IllegalStateException.class);
    }

    private static User user(Long id, String username) throws Exception {
        User u = new User(username, username + "@example.com", "hash", username);
        Field f = User.class.getDeclaredField("id");
        f.setAccessible(true);
        f.set(u, id);
        return u;
    }
}
