# Truth Files 網頁版：在容器內建置 Flutter Web，再用 nginx 提供網頁並把 /api 轉給後端。
# 建置內容（context）是 app/；nginx.conf 由 compose 的 additional_contexts（deploy-web）提供。
# APP 只用相對路徑 /api 呼叫後端，不含任何機密（Gemini Key 只在後端）。

FROM ghcr.io/cirruslabs/flutter:3.38.5 AS build
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --dart-define=API_BASE_URL=/api

FROM nginx:1.29-alpine
COPY --from=deploy-web nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build/web /usr/share/nginx/html
HEALTHCHECK --interval=10s --timeout=5s --start-period=10s --retries=6 \
  CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
