# 部署說明

> 狀態：待 Phase 9 完成後補齊。

預計流程：VM 安裝 Docker → clone Repository → `cp .env.example .env` 並填值 → `docker compose up -d` → 開放 8080 port → 平板在同一網路以 `http://<VM-IP>:8080/api` 連線。
