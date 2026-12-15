package com.truthfiles.policedb;

import com.fasterxml.jackson.annotation.JsonInclude;
import java.util.ArrayList;
import java.util.List;

/**
 * 警政資料庫的篩選條件。全部欄位可省略（null＝不限）；文字欄位必須是 options 裡列出的值。
 * 這個 record 也是 case_data_checks.query_spec 的 filter／base 格式。
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record PoliceDbFilter(Integer year, String accidentClass, String county, Integer month,
                             Integer hourFrom, Integer hourTo, String weather, String roadType,
                             String accidentType, String primaryCause) {

    public static final PoliceDbFilter ALL = new PoliceDbFilter(null, null, null, null, null, null, null, null, null, null);

    /** 只保留年度條件（計算「占同年度全部事故的比例」用）。 */
    public PoliceDbFilter yearOnly() {
        return new PoliceDbFilter(year, null, null, null, null, null, null, null, null, null);
    }

    int hourMin() { return hourFrom == null ? 0 : hourFrom; }

    int hourMax() { return hourTo == null ? 23 : hourTo; }

    boolean hasHourRange() { return hourFrom != null || hourTo != null; }

    /** 數值範圍檢查；文字值的白名單檢查在 TrafficSnapshot 做。 */
    public List<String> rangeErrors() {
        List<String> errors = new ArrayList<>();
        if (month != null && (month < 1 || month > 12)) errors.add("月份需介於 1–12");
        if (hourFrom != null && (hourFrom < 0 || hourFrom > 23)) errors.add("起始時段需介於 0–23");
        if (hourTo != null && (hourTo < 0 || hourTo > 23)) errors.add("結束時段需介於 0–23");
        if (hourMin() > hourMax()) errors.add("起始時段不可大於結束時段");
        if (year != null && (year < 1990 || year > 2100)) errors.add("年度不正確");
        return errors;
    }

    /** 給畫面顯示的條件摘要，例如「2025 年・A1・22–23 時」。 */
    public String describe() {
        List<String> parts = new ArrayList<>();
        if (year != null) parts.add(year + " 年");
        if (accidentClass != null) parts.add(accidentClass);
        parts.add(county == null ? "全國" : county);
        if (month != null) parts.add(month + " 月");
        if (hasHourRange()) parts.add(hourMin() == hourMax() ? hourMin() + " 時" : hourMin() + "–" + hourMax() + " 時");
        if (weather != null) parts.add("天候：" + weather);
        if (roadType != null) parts.add(roadType);
        if (accidentType != null) parts.add(accidentType);
        if (primaryCause != null) parts.add("肇因：" + primaryCause);
        return String.join("・", parts);
    }
}
