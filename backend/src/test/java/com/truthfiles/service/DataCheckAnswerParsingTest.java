package com.truthfiles.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.truthfiles.exception.ApiException;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

/** 查證答案的輸入格式與遮蔽／比例計算。 */
class DataCheckAnswerParsingTest {

    @Test
    void integersAcceptThousandsSeparatorsAndUnit() {
        assertThat(DataCheckService.parseInteger("15,217")).isEqualTo(15217);
        assertThat(DataCheckService.parseInteger(" 15217 件 ")).isEqualTo(15217);
        assertThat(DataCheckService.parseInteger("15，217")).isEqualTo(15217);
        assertThatThrownBy(() -> DataCheckService.parseInteger("一萬五")).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> DataCheckService.parseInteger("-3")).isInstanceOf(ApiException.class);
    }

    @Test
    void percentsAcceptPercentSign() {
        assertThat(DataCheckService.parsePercent("10.5%")).isEqualByComparingTo("10.5");
        assertThat(DataCheckService.parsePercent("10.5 ％")).isEqualByComparingTo("10.5");
        assertThatThrownBy(() -> DataCheckService.parsePercent("約一成")).isInstanceOf(ApiException.class);
    }

    @Test
    void suppressionAndPercent() {
        assertThat(PoliceDbService.hidden(0, 3)).isFalse();
        assertThat(PoliceDbService.hidden(1, 3)).isTrue();
        assertThat(PoliceDbService.hidden(2, 3)).isTrue();
        assertThat(PoliceDbService.hidden(3, 3)).isFalse();
        assertThat(PoliceDbService.percent(42358, 403393)).isEqualByComparingTo(new BigDecimal("10.5"));
        assertThat(PoliceDbService.percent(1, 0)).isNull();
    }
}
