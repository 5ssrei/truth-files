# Truth Files 後端（Spring Boot）。由 deploy/docker-compose.yml 建置。
# 機密（DB 密碼、JWT、Gemini Key）不進映像檔：啟動時由 compose 從 .env 以環境變數傳入。
# 測試需要 Docker（Testcontainers），所以建置映像時略過，請另外執行 mvnw verify。

FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q -DskipTests package \
 && cp "$(ls target/*.jar | grep -v -- '-plain' | head -1)" /app.jar

FROM eclipse-temurin:17-jre
ENV TZ=Asia/Taipei \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=60 -Dfile.encoding=UTF-8"
RUN groupadd --system app && useradd --system --gid app --home /app app
WORKDIR /app
COPY --from=build /app.jar /app/app.jar
USER app
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=5s --start-period=60s --retries=12 \
  CMD curl -fs http://localhost:8080/api/cases > /dev/null || exit 1
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
