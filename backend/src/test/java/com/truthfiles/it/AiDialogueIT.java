package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.reset;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.truthfiles.ai.AiClient;
import com.truthfiles.ai.AiMessage;
import com.truthfiles.ai.AiReply;
import com.truthfiles.ai.AiUnavailableException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** AI 審問與證據分析（TF-001）。AI 以 Mockito 替身取代，不連外、不花費。 */
@AutoConfigureMockMvc
@TestPropertySource(properties = {"app.ai.max-messages-per-suspect=3", "app.ai.max-analyses-per-case=2"})
class AiDialogueIT extends MySqlIntegrationTest {

    private static final List<String> SECRET_FRAGMENTS = List.of(
            "挪用公款", "你是周志豪", "你是陳美玲", "干擾線索", "與命案無關", "布置成肇事逃逸", "絕對機密", "AI 輸出被驗證擋下");

    @Autowired MockMvc mvc;
    @MockitoBean AiClient ai;

    private final List<String> responses = new ArrayList<>();
    private String token;
    private int pid;
    private int zhou;
    private int wang;

    @Override
    protected Resource seedScript() {
        return new FileSystemResource(Path.of("..", "database", "seed_tf001.sql"));
    }

    @BeforeEach
    void startCase() throws Exception {
        reset(ai);
        token = register("detective");
        int caseId = new JdbcTemplate(dataSource).queryForObject("SELECT case_id FROM cases WHERE case_code='TF-001'", Integer.class);
        pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), token), "$.progressId");
        String suspects = call(get("/api/cases/" + caseId + "/suspects"), status().isOk(), null);
        zhou = JsonPath.<List<Integer>>read(suspects, "$[?(@.name == '周志豪')].caseSuspectId").get(0);
        wang = JsonPath.<List<Integer>>read(suspects, "$[?(@.name == '王建國')].caseSuspectId").get(0);
    }

    @Test
    void promptContainsOnlyOwnPersonaAndCollectedEvidence() throws Exception {
        investigate("事故現場（路口）"); // 消失的煞車痕、驗屍初步報告、死者的手機
        when(ai.generate(anyString(), anyList())).thenReturn(new AiReply("（冷笑）我十點就回家了。", 42));

        String res = talk(zhou, "你昨晚十點後在哪裡？", null, status().isOk());
        assertThat(JsonPath.<String>read(res, "$.reply.content")).isEqualTo("（冷笑）我十點就回家了。");
        assertThat(JsonPath.<String>read(res, "$.reply.sender")).isEqualTo("SUSPECT");
        assertThat(JsonPath.<Integer>read(res, "$.questionsLeft")).isEqualTo(2);

        ArgumentCaptor<String> system = ArgumentCaptor.forClass(String.class);
        verify(ai).generate(system.capture(), anyList());
        String prompt = system.getValue();
        assertThat(prompt).contains("你是周志豪", "驗屍初步報告", "死者的手機", "消失的煞車痕");
        assertThat(prompt).doesNotContain("門禁刷卡紀錄：", "排水溝裡的輪胎扳手：", "審計對帳單與便條："); // 尚未取得
        assertThat(prompt).doesNotContain("你是陳美玲", "你是王建國", "你是林思妤");                   // 其他人的設定

        String history = call(get("/api/progress/" + pid + "/dialogue/" + zhou), status().isOk(), token);
        assertThat(JsonPath.<List<String>>read(history, "$.messages[*].sender")).containsExactly("PLAYER", "SUSPECT");
        assertThat(new JdbcTemplate(dataSource).queryForObject(
                "SELECT tokens_used FROM dialogue_messages WHERE sender='SUSPECT'", Integer.class)).isEqualTo(42);
        assertNoSecrets();
    }

    @Test
    void confessionIsRegeneratedThenReplacedByFallback() throws Exception {
        when(ai.generate(anyString(), anyList()))
                .thenReturn(new AiReply("好吧，是我殺了他。", 10))
                .thenReturn(new AiReply("我承認是我下的手。", 10));
        String res = talk(zhou, "你承認吧！", null, status().isOk());
        String reply = JsonPath.read(res, "$.reply.content");
        assertThat(reply).doesNotContain("殺").contains("不想回答");
        verify(ai, times(2)).generate(anyString(), anyList());

        // 後端留下 SYSTEM 紀錄，但不回傳給 APP
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM dialogue_messages WHERE sender='SYSTEM'", Integer.class)).isEqualTo(1);
        String history = call(get("/api/progress/" + pid + "/dialogue/" + zhou), status().isOk(), token);
        assertThat(JsonPath.<List<String>>read(history, "$.messages[*].sender")).containsExactly("PLAYER", "SUSPECT");
        assertNoSecrets();
    }

    @Test
    void mentioningUncollectedEvidenceIsBlockedButRetrySucceeds() throws Exception {
        when(ai.generate(anyString(), anyList()))
                .thenReturn(new AiReply("我才沒碰過什麼輪胎扳手。", 10))
                .thenReturn(new AiReply("我什麼都不知道。", 10));
        String res = talk(zhou, "你有去倉庫嗎？", null, status().isOk());
        assertThat(JsonPath.<String>read(res, "$.reply.content")).isEqualTo("我什麼都不知道。");

        @SuppressWarnings("unchecked")
        ArgumentCaptor<List<AiMessage>> convo = ArgumentCaptor.forClass(List.class);
        verify(ai, times(2)).generate(anyString(), convo.capture());
        assertThat(convo.getAllValues().get(1).get(convo.getAllValues().get(1).size() - 1).text()).contains("系統提醒");
    }

    @Test
    void presentedEvidenceMustBeCollected() throws Exception {
        long badge = new JdbcTemplate(dataSource).queryForObject("""
                SELECT ce.case_evidence_id FROM case_evidence ce JOIN evidence e ON e.evidence_id = ce.evidence_id
                WHERE e.name = '門禁刷卡紀錄'""", Long.class);
        talk(zhou, "這是什麼？", badge, status().isBadRequest());
        verify(ai, never()).generate(anyString(), anyList());

        investigate("公司辦公室");
        when(ai.generate(anyString(), anyList())).thenReturn(new AiReply("（臉色發白）那……那是系統出錯。", 20));
        String res = talk(zhou, "這是什麼？", badge, status().isOk());
        assertThat(JsonPath.<String>read(res, "$.question.content")).startsWith("〔出示證據：門禁刷卡紀錄〕");
        ArgumentCaptor<String> system = ArgumentCaptor.forClass(String.class);
        verify(ai).generate(system.capture(), anyList());
        assertThat(system.getValue()).contains("偵探這一回合向你出示的證據");
    }

    @Test
    void questionLimitPerSuspect() throws Exception {
        when(ai.generate(anyString(), anyList())).thenReturn(new AiReply("我在小吃店喝酒。", 5));
        for (int i = 0; i < 3; i++) talk(wang, "第 " + i + " 題", null, status().isOk());
        talk(wang, "再問一題", null, status().isTooManyRequests());
        verify(ai, times(3)).generate(anyString(), anyList());
        String history = call(get("/api/progress/" + pid + "/dialogue/" + wang), status().isOk(), token);
        assertThat(JsonPath.<Integer>read(history, "$.questionsLeft")).isZero();
        talk(zhou, "換人問", null, status().isOk()); // 每位嫌疑犯各自計算
    }

    @Test
    void aiUnavailableReturns503AndSavesNothing() throws Exception {
        when(ai.generate(anyString(), anyList())).thenThrow(new AiUnavailableException("timeout"));
        String res = talk(zhou, "你在哪？", null, status().isServiceUnavailable());
        assertThat(res).doesNotContain("timeout");
        String history = call(get("/api/progress/" + pid + "/dialogue/" + zhou), status().isOk(), token);
        assertThat(JsonPath.<List<Object>>read(history, "$.messages")).isEmpty();
        assertThat(JsonPath.<Integer>read(history, "$.questionsLeft")).isEqualTo(3);
    }

    @Test
    void otherPlayersAndOtherCasesAreRejected() throws Exception {
        String other = register("intruder");
        call(json(post("/api/progress/" + pid + "/dialogue"), "{\"caseSuspectId\":" + zhou + ",\"message\":\"hi\"}"),
                status().isNotFound(), other);
        call(get("/api/progress/" + pid + "/dialogue/" + zhou), status().isNotFound(), other);
        call(json(post("/api/progress/" + pid + "/analyze"), "{\"caseEvidenceIds\":[1,2]}"), status().isNotFound(), other);
        talk(99999, "你是誰", null, status().isNotFound());
        verify(ai, never()).generate(anyString(), anyList());
    }

    @Test
    void analysisUsesOnlyPublicDataAndSelectedEvidence() throws Exception {
        investigate("事故現場（路口）");
        List<Integer> ids = JsonPath.read(call(get("/api/progress/" + pid + "/inventory"), status().isOk(), token),
                "$[*].caseEvidenceId");
        when(ai.generate(anyString(), anyList())).thenReturn(new AiReply("1. 沒有煞車痕，與車禍說法不符。", 30));

        String body = "{\"caseEvidenceIds\":[" + ids.get(0) + "," + ids.get(1) + "]}";
        String res = call(json(post("/api/progress/" + pid + "/analyze"), body), status().isOk(), token);
        assertThat(JsonPath.<String>read(res, "$.analysis")).contains("煞車痕");
        assertThat(JsonPath.<Integer>read(res, "$.analysesLeft")).isEqualTo(1);

        ArgumentCaptor<String> system = ArgumentCaptor.forClass(String.class);
        verify(ai).generate(system.capture(), anyList());
        for (String s : List.of("挪用", "你是周志豪", "你是陳美玲", "你是王建國", "你是林思妤", "380", "22:33", "門禁刷卡紀錄", "布置成肇事逃逸")) {
            assertThat(system.getValue()).as("分析 prompt 不可含機密：" + s).doesNotContain(s);
        }

        // 未取得的證據不能分析
        long badge = new JdbcTemplate(dataSource).queryForObject("""
                SELECT ce.case_evidence_id FROM case_evidence ce JOIN evidence e ON e.evidence_id = ce.evidence_id
                WHERE e.name = '門禁刷卡紀錄'""", Long.class);
        call(json(post("/api/progress/" + pid + "/analyze"), "{\"caseEvidenceIds\":[" + ids.get(0) + "," + badge + "]}"),
                status().isBadRequest(), token);

        call(json(post("/api/progress/" + pid + "/analyze"), body), status().isOk(), token);
        call(json(post("/api/progress/" + pid + "/analyze"), body), status().isTooManyRequests(), token);
        assertThat(JsonPath.<Integer>read(call(get("/api/progress/" + pid + "/analyze"), status().isOk(), token),
                "$.analysesLeft")).isZero();
        assertNoSecrets();
    }

    @Test
    void analysisNamingTheKillerFallsBack() throws Exception {
        investigate("事故現場（路口）");
        List<Integer> ids = JsonPath.read(call(get("/api/progress/" + pid + "/inventory"), status().isOk(), token),
                "$[*].caseEvidenceId");
        when(ai.generate(anyString(), anyList())).thenReturn(new AiReply("兇手就是周志豪。", 5));
        String res = call(json(post("/api/progress/" + pid + "/analyze"),
                "{\"caseEvidenceIds\":[" + ids.get(0) + "," + ids.get(1) + "]}"), status().isOk(), token);
        assertThat(JsonPath.<String>read(res, "$.analysis")).doesNotContain("周志豪").contains("關聯還不明確");
    }

    @Test
    void noAiAfterCaseEnds() throws Exception {
        for (int i = 0; i < 3; i++) {
            call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + wang + "}"), status().isOk(), token);
        }
        talk(zhou, "還有話說嗎？", null, status().isConflict());
        verify(ai, never()).generate(any(), any());
    }

    // ---------------------------------------------------------------- helpers

    private void investigate(String loc) throws Exception {
        call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"" + loc + "\"}"), status().isOk(), token);
    }

    private String talk(int suspect, String msg, Long evidence, ResultMatcher expected) throws Exception {
        String body = "{\"caseSuspectId\":" + suspect + ",\"message\":\"" + msg + "\""
                + (evidence == null ? "" : ",\"presentedEvidenceId\":" + evidence) + "}";
        return call(json(post("/api/progress/" + pid + "/dialogue"), body), expected, token);
    }

    private String register(String username) throws Exception {
        String body = "{\"username\":\"" + username + "\",\"email\":\"" + username + "@example.com\","
                + "\"password\":\"password123\",\"displayName\":\"" + username + "\"}";
        return JsonPath.read(call(json(post("/api/auth/register"), body), status().isCreated(), null), "$.token");
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder b, String body) {
        return b.contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String call(MockHttpServletRequestBuilder req, ResultMatcher expected, String tok) throws Exception {
        if (tok != null) req.header("Authorization", "Bearer " + tok);
        String body = mvc.perform(req).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
        responses.add(body);
        return body;
    }

    private void assertNoSecrets() {
        for (String body : responses) {
            for (String s : SECRET_FRAGMENTS) assertThat(body).as("不可外洩：" + s).doesNotContain(s);
        }
    }
}
