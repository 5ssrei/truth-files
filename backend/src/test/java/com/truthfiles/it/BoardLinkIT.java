package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.nio.charset.StandardCharsets;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** 線索牆紅線：存到資料庫、只接受自己的進度／已取得的證據／本案嫌疑犯，且不影響計分。 */
@AutoConfigureMockMvc
class BoardLinkIT extends MySqlIntegrationTest {

    @Autowired MockMvc mvc;

    @Test
    void linksPersistAndAreIdempotent() throws Exception {
        String token = register("board1");
        String p = startAndSearchLobby(token);
        assertThat(links(p, token)).isEqualTo("[]");

        // 一張證據可以連多位嫌疑犯；重複連線不會重複
        call(put(p + "/board-links/101/12"), status().isNoContent(), token);
        call(put(p + "/board-links/101/12"), status().isNoContent(), token);
        call(put(p + "/board-links/101/13"), status().isNoContent(), token);
        String body = links(p, token);
        assertThat((List<Integer>) JsonPath.read(body, "$[*].caseSuspectId")).containsExactlyInAnyOrder(12, 13);
        // 只回傳玩家自己連的線，不透露證據真正關聯到誰
        assertThat(body).doesNotContain("related", "key", "correct", "points");

        call(delete(p + "/board-links/101/12"), status().isNoContent(), token);
        call(delete(p + "/board-links/101/12"), status().isNoContent(), token);
        assertThat((List<Integer>) JsonPath.read(links(p, token), "$[*].caseSuspectId")).containsExactly(13);
    }

    @Test
    void rejectsUncollectedEvidenceForeignSuspectsAndOtherPlayers() throws Exception {
        String token = register("board2");
        String p = startAndSearchLobby(token);
        call(put(p + "/board-links/103/12"), status().isBadRequest(), token); // 辦公室的證據還沒取得
        call(put(p + "/board-links/101/999"), status().isBadRequest(), token);

        String other = register("board3");
        call(get(p + "/board-links"), status().isNotFound(), other);
        call(put(p + "/board-links/101/12"), status().isNotFound(), other);
        call(delete(p + "/board-links/101/12"), status().isNotFound(), other);
        call(get(p + "/board-links"), status().isUnauthorized(), null);
        call(put(p + "/board-links/101/12"), status().isUnauthorized(), null);
        assertThat(links(p, token)).isEqualTo("[]");
    }

    @Test
    void linksDoNotAffectScoreAndAreDeletedWithThePlayer() throws Exception {
        String token = register("board4");
        String p = startAndSearchLobby(token);
        call(put(p + "/board-links/101/11"), status().isNoContent(), token);
        String result = call(post(p + "/accuse").contentType(MediaType.APPLICATION_JSON).content("{\"caseSuspectId\":12}"),
                status().isOk(), token);
        assertThat((Integer) JsonPath.read(result, "$.scoreAwarded")).isEqualTo(700); // 500 + 鞋印 200

        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM user_board_links", Integer.class)).isEqualTo(1);
        jdbc.update("DELETE FROM users WHERE username = 'board4'");
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM user_board_links", Integer.class)).isZero();
    }

    private String startAndSearchLobby(String token) throws Exception {
        int pid = JsonPath.read(call(post("/api/cases/1/start"), status().isOk(), token), "$.progressId");
        String p = "/api/progress/" + pid;
        call(post(p + "/investigate").contentType(MediaType.APPLICATION_JSON).content("{\"location\":\"畫廊大廳\"}"),
                status().isOk(), token);
        return p;
    }

    private String links(String p, String token) throws Exception {
        return call(get(p + "/board-links"), status().isOk(), token);
    }

    private String register(String username) throws Exception {
        return JsonPath.read(call(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content("""
                {"username":"%s","email":"%s@example.com","password":"password123","displayName":"%s"}"""
                .formatted(username, username, username)), status().isCreated(), null), "$.token");
    }

    private String call(MockHttpServletRequestBuilder b, ResultMatcher expected, String token) throws Exception {
        if (token != null) b.header("Authorization", "Bearer " + token);
        return mvc.perform(b).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }
}
