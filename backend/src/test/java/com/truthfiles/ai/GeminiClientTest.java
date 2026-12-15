package com.truthfiles.ai;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.client.ExpectedCount.once;
import static org.springframework.test.web.client.ExpectedCount.times;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import com.truthfiles.config.AiProperties;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

/** 不連外：用 MockRestServiceServer 模擬 Gemini API。 */
class GeminiClientTest {

    private static final String URL = "https://gemini.test/v1beta/models/gemini-test:generateContent";
    private static final String OK = """
            {"candidates":[{"content":{"role":"model","parts":[{"text":"思考中","thought":true},{"text":"  我整晚都在家。 "}]}}],
             "usageMetadata":{"promptTokenCount":100,"candidatesTokenCount":12,"totalTokenCount":112}}""";

    private MockRestServiceServer server;
    private GeminiClient client;

    @BeforeEach
    void setUp() {
        AiProperties props = new AiProperties("gemini", 5, 2, 0, 20, 5, 200, 16, 150,
                new AiProperties.Gemini("test-key-123", "gemini-test", "https://gemini.test/v1beta", 0, 0.8, 512));
        RestClient.Builder builder = RestClient.builder();
        server = MockRestServiceServer.bindTo(builder).build();
        client = new GeminiClient(builder, props);
    }

    @Test
    void sendsKeyInHeaderAndBuildsRequest() {
        server.expect(once(), requestTo(URL))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("x-goog-api-key", "test-key-123"))
                .andExpect(jsonPath("$.systemInstruction.parts[0].text").value("系統"))
                .andExpect(jsonPath("$.contents[0].role").value("user"))
                .andExpect(jsonPath("$.contents[1].role").value("model"))
                .andExpect(jsonPath("$.contents[2].parts[0].text").value("你昨晚在哪？"))
                .andExpect(jsonPath("$.generationConfig.maxOutputTokens").value(512))
                .andExpect(jsonPath("$.generationConfig.thinkingConfig.thinkingBudget").value(0))
                .andRespond(withSuccess(OK, MediaType.APPLICATION_JSON));

        AiReply reply = client.generate("系統",
                List.of(AiMessage.user("你好"), AiMessage.model("……"), AiMessage.user("你昨晚在哪？")));
        assertThat(reply.text()).isEqualTo("我整晚都在家。");
        assertThat(reply.tokensUsed()).isEqualTo(112);
        server.verify();
    }

    @Test
    void retriesOnServerErrorAndRateLimit() {
        server.expect(once(), requestTo(URL)).andRespond(withServerError());
        server.expect(once(), requestTo(URL)).andRespond(withStatus(HttpStatus.TOO_MANY_REQUESTS));
        server.expect(once(), requestTo(URL)).andRespond(withSuccess(OK, MediaType.APPLICATION_JSON));
        assertThat(client.generate("s", List.of(AiMessage.user("q"))).text()).isEqualTo("我整晚都在家。");
        server.verify();
    }

    @Test
    void givesUpAfterMaxRetries() {
        server.expect(times(3), requestTo(URL)).andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));
        assertThatThrownBy(() -> client.generate("s", List.of(AiMessage.user("q"))))
                .isInstanceOf(AiUnavailableException.class);
        server.verify();
    }

    @Test
    void doesNotRetryOnBadKeyAndNeverLeaksKey() {
        server.expect(once(), requestTo(URL)).andRespond(withStatus(HttpStatus.NOT_FOUND).contentType(MediaType.APPLICATION_JSON)
                .body("{\"error\":{\"code\":404,\"message\":\"model gone for key test-key-123\"}}"));
        assertThatThrownBy(() -> client.generate("s", List.of(AiMessage.user("q"))))
                .isInstanceOf(AiUnavailableException.class)
                .hasMessageContaining("model gone")
                .hasMessageNotContaining("test-key-123");
        server.verify();
    }

    @Test
    void blockedOrEmptyResponseGivesEmptyText() {
        assertThat(GeminiClient.parse("{\"promptFeedback\":{\"blockReason\":\"SAFETY\"}}").text()).isEmpty();
        assertThat(GeminiClient.parse("{\"promptFeedback\":{\"blockReason\":\"SAFETY\"}}").tokensUsed()).isNull();
    }

    @Test
    void propertiesToStringHidesKey() {
        assertThat(new AiProperties.Gemini("secret-key", "m", "u", 0, 0.5, 10).toString()).doesNotContain("secret-key");
    }
}
