package com.truthfiles.policedb;

import tools.jackson.databind.json.JsonMapper;

/**
 * case_data_checks.query_spec（機密）：描述查證任務的標準答案「怎麼算」，不含答案本身。
 * <ul>
 *   <li>COUNT：符合 filter 的事故件數</li>
 *   <li>SHARE：filter 件數 ÷ base 件數 × 100（小數一位）</li>
 *   <li>TOP：符合 filter 的事故依 groupBy 分組，件數最多的類別（同票時都算對）</li>
 * </ul>
 */
public record QuerySpec(Measure measure, PoliceDbFilter filter, PoliceDbFilter base, Dimension groupBy) {

    public enum Measure { COUNT, SHARE, TOP }

    private static final JsonMapper JSON = JsonMapper.builder().build();

    public static QuerySpec parse(String json) {
        QuerySpec s = JSON.readValue(json, QuerySpec.class);
        if (s.measure() == null || s.filter() == null) throw new IllegalStateException("query_spec 缺少 measure 或 filter");
        if (s.measure() == Measure.SHARE && s.base() == null) throw new IllegalStateException("SHARE 需要 base");
        if (s.measure() == Measure.TOP && s.groupBy() == null) throw new IllegalStateException("TOP 需要 groupBy");
        return s;
    }
}
