package com.truthfiles.policedb;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;

/** query_spec 的格式，以及 seed_tf002.sql 裡的 3 題都能正確解析。 */
class QuerySpecTest {

    @Test
    void parsesAllThreeMeasures() {
        QuerySpec count = QuerySpec.parse("{\"measure\":\"COUNT\",\"filter\":{\"year\":2025,\"hourFrom\":22,\"hourTo\":23}}");
        assertThat(count.filter().hourMin()).isEqualTo(22);
        assertThat(count.filter().describe()).isEqualTo("2025 年・全國・22–23 時");
        QuerySpec share = QuerySpec.parse("{\"measure\":\"SHARE\",\"filter\":{\"weather\":\"雨\"},\"base\":{\"year\":2025}}");
        assertThat(share.base().year()).isEqualTo(2025);
        QuerySpec top = QuerySpec.parse("{\"measure\":\"TOP\",\"filter\":{\"accidentClass\":\"A1\"},\"groupBy\":\"PRIMARY_CAUSE\"}");
        assertThat(top.groupBy()).isEqualTo(Dimension.PRIMARY_CAUSE);
    }

    @Test
    void rejectsIncompleteSpecs() {
        assertThatThrownBy(() -> QuerySpec.parse("{\"measure\":\"SHARE\",\"filter\":{}}")).hasMessageContaining("base");
        assertThatThrownBy(() -> QuerySpec.parse("{\"measure\":\"TOP\",\"filter\":{}}")).hasMessageContaining("groupBy");
        assertThatThrownBy(() -> QuerySpec.parse("{\"filter\":{}}")).hasMessageContaining("measure");
    }

    @Test
    void tf002SeedSpecsParseAndUseThreeDifferentDimensions() throws Exception {
        String seed = Files.readString(Path.of("..", "database", "seed_tf002.sql"));
        Matcher m = Pattern.compile("'(\\{\"measure\".*?\\})'").matcher(seed);
        List<QuerySpec> specs = new ArrayList<>();
        while (m.find()) specs.add(QuerySpec.parse(m.group(1)));
        assertThat(specs).hasSize(3);
        assertThat(specs.get(0).filter().hasHourRange()).isTrue();         // 時段
        assertThat(specs.get(1).filter().weather()).isEqualTo("雨");        // 天候
        assertThat(specs.get(2).groupBy()).isEqualTo(Dimension.PRIMARY_CAUSE); // 肇因
    }

    @Test
    void filterRangeErrors() {
        assertThat(new PoliceDbFilter(null, null, null, 13, null, null, null, null, null, null).rangeErrors()).isNotEmpty();
        assertThat(new PoliceDbFilter(null, null, null, null, 20, 3, null, null, null, null).rangeErrors()).isNotEmpty();
        assertThat(PoliceDbFilter.ALL.rangeErrors()).isEmpty();
    }
}
