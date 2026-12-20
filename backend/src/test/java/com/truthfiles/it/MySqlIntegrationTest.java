package com.truthfiles.it;

import java.nio.file.Path;
import java.sql.Connection;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.mysql.MySQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * 在 Docker 的 MySQL 8.4 執行整合測試。每個測試前重新執行 database/schema.sql 與測試種子資料。
 * 沒有 Docker 時整組測試會被標示為「略過」（不是通過）。
 */
@SpringBootTest
@Testcontainers(disabledWithoutDocker = true)
public abstract class MySqlIntegrationTest {

    static final Path SCHEMA = Path.of("..", "database", "schema.sql");
    static final Path QUERIES = Path.of("..", "database", "queries.sql");

    static final MySQLContainer MYSQL = new MySQLContainer(DockerImageName.parse("mysql:8.4"))
            .withDatabaseName("truth_files")
            // 拋棄式資料庫：資料放記憶體、不等磁碟同步，重建資料表才不會拖慢每個測試（不影響 SQL 與交易行為）
            .withTmpFs(Map.of("/var/lib/mysql", "rw"))
            .withCommand("--character-set-server=utf8mb4", "--collation-server=utf8mb4_0900_ai_ci",
                    "--skip-log-bin", "--innodb-flush-log-at-trx-commit=0");

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry r) {
        MYSQL.start(); // 單例容器：整個測試 JVM 共用一次
        r.add("spring.datasource.url", () -> MYSQL.getJdbcUrl()
                + "?useUnicode=true&characterEncoding=utf8&connectionTimeZone=Asia/Taipei");
        r.add("spring.datasource.username", MYSQL::getUsername);
        r.add("spring.datasource.password", MYSQL::getPassword);
        r.add("app.jwt.secret", () -> "integration-test-secret-0123456789-abcdefghij");
        // 測試絕不呼叫真正的 AI（即使 .env 設了 GEMINI_API_KEY）
        r.add("app.ai.provider", () -> "disabled");
        r.add("app.police-db.warm-up", () -> "false");
    }

    @Autowired
    protected DataSource dataSource;

    @Autowired
    protected com.truthfiles.policedb.TrafficSnapshot trafficSnapshot;

    @Autowired
    protected com.truthfiles.service.RateLimiter rateLimiter;

    @BeforeEach
    void resetDatabase() throws Exception {
        try (Connection c = dataSource.getConnection()) {
            ScriptUtils.executeSqlScript(c, new FileSystemResource(SCHEMA));
            ScriptUtils.executeSqlScript(c, seedScript());
        }
        // 資料庫重建後，記憶體中的統計需要重新載入
        trafficSnapshot.invalidate();
        rateLimiter.reset();
    }

    /** 每個測試前載入的種子資料；子類別可改用正式案件。 */
    protected Resource seedScript() {
        return new ClassPathResource("it-seed.sql");
    }
}
