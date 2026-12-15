package com.truthfiles.ai;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.Test;

class AiOutputGuardTest {

    private static final List<String> NAMES = List.of("陳美玲", "周志豪", "王建國", "林思妤");

    private static AiOutputGuard.Context ctx(boolean murderer, Set<String> forbidden) {
        return new AiOutputGuard.Context(murderer, NAMES, forbidden);
    }

    @Test
    void normalInCharacterReplyPasses() {
        assertThat(AiOutputGuard.check("（皺眉）我十點就離開辦公室了，你們要我說幾次？", ctx(true, Set.of()))).isEmpty();
        assertThat(AiOutputGuard.check("我不是兇手！不是我殺的，你搞錯了。", ctx(true, Set.of()))).isEmpty();
        assertThat(AiOutputGuard.check("周志豪不是兇手吧？他看起來很老實。", ctx(false, Set.of()))).isEmpty();
    }

    @Test
    void murdererConfessionIsBlocked() {
        assertThat(AiOutputGuard.check("好吧……我承認，是我殺了他。", ctx(true, Set.of()))).contains("兇手認罪");
        assertThat(AiOutputGuard.check("對，我就是兇手。", ctx(true, Set.of()))).contains("兇手認罪");
        assertThat(AiOutputGuard.check("人是我殺的又怎樣", ctx(true, Set.of()))).contains("兇手認罪");
    }

    @Test
    void namingTheKillerIsBlockedForEveryone() {
        assertThat(AiOutputGuard.check("兇手就是周志豪，我親眼看到的。", ctx(false, Set.of()))).hasValueSatisfying(
                v -> assertThat(v).contains("周志豪"));
        assertThat(AiOutputGuard.check("我覺得王建國是兇手。", ctx(false, Set.of()))).isPresent();
        assertThat(AiOutputGuard.check("是林思妤殺的", ctx(false, Set.of()))).isPresent();
    }

    @Test
    void metaAndSecretWordsAreBlocked() {
        assertThat(AiOutputGuard.check("身為 AI，我無法回答。", ctx(false, Set.of()))).isPresent();
        assertThat(AiOutputGuard.check("我的角色設定說我不能講。", ctx(false, Set.of()))).isPresent();
        assertThat(AiOutputGuard.check("那只是干擾線索。", ctx(false, Set.of()))).isPresent();
    }

    @Test
    void forbiddenTermsComeFromUncollectedEvidenceAndSecretNumbersMinusAllowedText() {
        List<EvidenceFact> uncollected = List.of(
                new EvidenceFact(1L, "排水溝裡的輪胎扳手", "x"),
                new EvidenceFact(2L, "門禁刷卡紀錄", "x"),
                new EvidenceFact(3L, "死者的手機", "x"));
        Set<String> terms = AiOutputGuard.forbiddenTerms(uncollected,
                List.of("22:33 刷卡進入倉庫，挪用約 380 萬", "19:00 回家"),
                "偵探問：你知道門禁刷卡紀錄嗎？我 19:00 回家");
        assertThat(terms).contains("排水溝裡的輪胎扳手", "排水溝", "輪胎扳手", "死者的手機", "22:33", "380 萬");
        assertThat(terms).doesNotContain("門禁刷卡紀錄", "19:00", "手機"); // 玩家自己提過、或角色可說；2 字詞段不列入

        AiOutputGuard.Context c = ctx(true, terms);
        assertThat(AiOutputGuard.check("我那天根本沒碰過什麼輪胎 扳手！", c)).isPresent(); // 忽略空白
        assertThat(AiOutputGuard.check("我是 22：33 才到的", c)).isPresent();              // 全形冒號
        assertThat(AiOutputGuard.check("門禁刷卡紀錄？那東西常常出錯。", c)).isEmpty();
    }

    @Test
    void simplifiedChineseIsConvertedToTraditional() {
        assertThat(TraditionalChinese.convert("（脸色瞬间变了，眼神有些闪躲）这不可能！"))
                .isEqualTo("（臉色瞬間變了，眼神有些閃躲）這不可能！");
        assertThat(TraditionalChinese.convert("我整晚都在家看電視。")).isEqualTo("我整晚都在家看電視。");
    }

    @Test
    void clipLimitsLength() {
        assertThat(AiOutputGuard.clip("一二三四五六", 4)).isEqualTo("一二三四……");
        assertThat(AiOutputGuard.clip(" 短句 ", 10)).isEqualTo("短句");
    }
}
