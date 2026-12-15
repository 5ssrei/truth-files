package com.truthfiles.web;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.truthfiles.config.SecurityConfig;
import com.truthfiles.controller.CaseController;
import com.truthfiles.controller.MeController;
import com.truthfiles.controller.ProgressController;
import com.truthfiles.dto.MeDto;
import com.truthfiles.entity.User;
import com.truthfiles.security.JwtAuthFilter;
import com.truthfiles.security.JwtService;
import com.truthfiles.service.AccusationService;
import com.truthfiles.service.AnalysisService;
import com.truthfiles.service.DataCheckService;
import com.truthfiles.service.DialogueService;
import com.truthfiles.service.CaseService;
import com.truthfiles.service.ProgressService;
import com.truthfiles.service.UserService;
import java.lang.reflect.Field;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/** 不需資料庫：驗證 JWT 驗證與公開／受保護端點。 */
@WebMvcTest(controllers = {CaseController.class, MeController.class, ProgressController.class})
@Import({SecurityConfig.class, JwtService.class, JwtAuthFilter.class})
@EnableConfigurationProperties(com.truthfiles.config.JwtProperties.class)
@TestPropertySource(properties = "app.jwt.secret=web-test-secret-web-test-secret-0123456789")
class SecurityWebTest {

    @Autowired MockMvc mvc;
    @Autowired JwtService jwt;

    @MockitoBean CaseService caseService;
    @MockitoBean ProgressService progressService;
    @MockitoBean AccusationService accusationService;
    @MockitoBean UserService userService;
    @MockitoBean DialogueService dialogueService;
    @MockitoBean DataCheckService dataCheckService;
    @MockitoBean AnalysisService analysisService;

    @Test
    void publicCaseListNeedsNoToken() throws Exception {
        when(caseService.listPublished()).thenReturn(List.of());
        mvc.perform(get("/api/cases")).andExpect(status().isOk());
    }

    @Test
    void protectedEndpointsReturn401JsonWithoutToken() throws Exception {
        mvc.perform(get("/api/me")).andExpect(status().isUnauthorized()).andExpect(jsonPath("$.status").value(401));
        mvc.perform(post("/api/cases/1/start")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/progress/1/accuse").contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseSuspectId\":1}")).andExpect(status().isUnauthorized());
    }

    @Test
    void invalidTokenIsRejected() throws Exception {
        mvc.perform(get("/api/me").header("Authorization", "Bearer forged.token.value"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void validTokenReachesController() throws Exception {
        when(userService.me(7L)).thenReturn(new MeDto(7L, "watson", "w@example.com", "Watson", "PLAYER", null,
                List.of()));
        mvc.perform(get("/api/me").header("Authorization", "Bearer " + jwt.createToken(user(7L))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.username").value("watson"));
    }

    @Test
    void aiEndpointsNeedTokenAndValidInput() throws Exception {
        mvc.perform(post("/api/progress/1/dialogue").contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseSuspectId\":1,\"message\":\"hi\"}")).andExpect(status().isUnauthorized());
        String bearer = "Bearer " + jwt.createToken(user(7L));
        mvc.perform(post("/api/progress/1/dialogue").header("Authorization", bearer).contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseSuspectId\":1,\"message\":\"" + "問".repeat(201) + "\"}")).andExpect(status().isBadRequest());
        mvc.perform(post("/api/progress/1/dialogue").header("Authorization", bearer).contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseSuspectId\":1,\"message\":\"  \"}")).andExpect(status().isBadRequest());
        mvc.perform(post("/api/progress/1/analyze").header("Authorization", bearer).contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseEvidenceIds\":[1]}")).andExpect(status().isBadRequest());
        mvc.perform(post("/api/progress/1/analyze").header("Authorization", bearer).contentType(MediaType.APPLICATION_JSON)
                .content("{\"caseEvidenceIds\":[1,2,3,4]}")).andExpect(status().isBadRequest());
    }

    @Test
    void validationErrorsReturn400() throws Exception {
        mvc.perform(post("/api/progress/1/investigate").header("Authorization", "Bearer " + jwt.createToken(user(7L)))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"location\":\"\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void corsAllowsLocalFlutterWebButNotOtherOrigins() throws Exception {
        mvc.perform(options("/api/me").header("Origin", "http://localhost:54321")
                        .header("Access-Control-Request-Method", "GET")
                        .header("Access-Control-Request-Headers", "authorization"))
                .andExpect(status().isOk())
                .andExpect(header().string("Access-Control-Allow-Origin", "http://localhost:54321"));
        mvc.perform(options("/api/me").header("Origin", "https://evil.example.com")
                        .header("Access-Control-Request-Method", "GET"))
                .andExpect(status().isForbidden());
    }

    private static User user(Long id) throws Exception {
        User u = new User("watson", "w@example.com", "hash", "Watson");
        Field f = User.class.getDeclaredField("id");
        f.setAccessible(true);
        f.set(u, id);
        return u;
    }
}
