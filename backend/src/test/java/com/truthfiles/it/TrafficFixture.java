package com.truthfiles.it;

import org.springframework.jdbc.core.JdbcTemplate;

/**
 * 整合測試用的「測試事故列」。只存在於測試用的暫時資料庫（Testcontainers），不是公開資料，
 * 也不會寫進正式資料庫。
 */
final class TrafficFixture {

    private TrafficFixture() {}

    private static int seq = 0;

    static long batch(JdbcTemplate jdbc, String name) {
        jdbc.update("""
                INSERT INTO data_import_batches (dataset_name, source_url, license_name, license_url, source_file,
                  file_sha256, status, finished_at)
                VALUES (?, 'https://example.test/dataset', '政府資料開放授權條款－第1版', 'https://data.gov.tw/license',
                  'fixture.csv', SHA2(?, 256), 'SUCCESS', NOW())""", name, name + System.nanoTime());
        return jdbc.queryForObject("SELECT MAX(batch_id) FROM data_import_batches", Long.class);
    }

    /** 新增一筆測試事故；回傳 accident_id。 */
    static void row(JdbcTemplate jdbc, long batch, String cls, String at, String county, String weather,
                    String roadType, String accidentType, String cause, int deaths, int injuries) {
        jdbc.update("""
                INSERT INTO open_traffic_accidents (batch_id, accident_class, record_hash, occurred_at, county, district,
                  location_text, latitude, longitude, death_count, injury_count, weather, light, road_type, accident_type,
                  primary_cause)
                VALUES (?, ?, SHA2(?, 256), ?, ?, '測試區', ?, 23.500000, 120.500000, ?, ?, ?, '有照明且開啟', ?, ?, ?)""",
                batch, cls, "fixture-" + (++seq) + "-" + System.nanoTime(), at, county,
                "FIXTURE-LOCATION-" + seq, deaths, injuries, weather, roadType, accidentType, cause);
    }
}
