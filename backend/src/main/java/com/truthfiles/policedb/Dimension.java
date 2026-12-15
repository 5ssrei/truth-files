package com.truthfiles.policedb;

/**
 * 警政資料庫可以分組的維度（白名單）。只有統計用的粗粒度欄位：
 * 不含地點文字、鄉鎮市區、經緯度、精確時間、事故編號。
 */
public enum Dimension {
    YEAR("年度", "occurred_year"),
    ACCIDENT_CLASS("事故類別", "accident_class"),
    COUNTY("縣市", "county"),
    MONTH("月份", "MONTH(occurred_at)"),
    HOUR("時段（時）", "occurred_hour"),
    WEATHER("天候", "weather"),
    ROAD_TYPE("道路類別", "road_type"),
    ACCIDENT_TYPE("事故類型", "accident_type"),
    PRIMARY_CAUSE("主要肇因", "primary_cause");

    /** 原始資料沒有記載時的分組名稱。 */
    public static final String MISSING = "（未記載）";

    private final String label;
    private final String sqlExpr;

    Dimension(String label, String sqlExpr) {
        this.label = label;
        this.sqlExpr = sqlExpr;
    }

    public String label() { return label; }

    /** 固定的 SQL 欄位運算式（白名單，不含使用者輸入）。 */
    String sqlExpr() { return sqlExpr; }

    /** 這個維度的值是不是文字（文字類使用字典編碼）。 */
    boolean textual() {
        return this == ACCIDENT_CLASS || this == COUNTY || this == WEATHER || this == ROAD_TYPE
                || this == ACCIDENT_TYPE || this == PRIMARY_CAUSE;
    }
}
