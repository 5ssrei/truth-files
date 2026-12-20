# ER Diagram

共 20 張資料表。對應學校要求的 16 張表，另新增 `user_evidence`（玩家證據背包），因為 `case_evidence` 只描述案件設定，無法記錄個別玩家取得了什麼；Phase 9 新增 `case_data_checks`（案件的警政資料庫查證題）與 `user_data_checks`（玩家的查證紀錄）；Phase 11 新增 `user_board_links`（線索牆紅線）。

```mermaid
erDiagram
    users ||--o{ user_case_progress : plays
    cases ||--o{ user_case_progress : "played as"
    cases ||--o{ case_suspects : has
    suspects ||--o{ case_suspects : "appears in"
    cases ||--o{ case_evidence : has
    evidence ||--o{ case_evidence : "used in"
    cases ||--o{ case_clues : has
    clues ||--o{ case_clues : "used in"
    cases ||--|| case_solutions : "answer (secret)"
    case_suspects ||--o{ case_solutions : "is murderer"
    case_suspects ||--o{ case_evidence : "related to"
    case_evidence ||--o{ case_clues : "unlocks"
    user_case_progress ||--o{ user_evidence : collects
    case_evidence ||--o{ user_evidence : "collected as"
    user_evidence ||--o{ user_board_links : "linked from"
    case_suspects ||--o{ user_board_links : "linked to"
    user_case_progress ||--o{ investigation_logs : logs
    user_case_progress ||--o{ dialogue_sessions : talks
    case_suspects ||--o{ dialogue_sessions : "talked to"
    dialogue_sessions ||--o{ dialogue_messages : contains
    user_case_progress ||--o{ accusations : accuses
    case_suspects ||--o{ accusations : "accused"
    data_import_batches ||--o{ open_traffic_accidents : imports
    cases ||--o{ case_data_checks : "data checks"
    case_evidence ||--o| case_data_checks : "unlocked by"
    user_case_progress ||--o{ user_data_checks : answers
    case_data_checks ||--o{ user_data_checks : "answered as"

    users { bigint user_id PK  varchar username UK  varchar email UK  varchar password_hash  enum role  bool is_demo }
    cases { bigint case_id PK  varchar case_code UK  varchar title  tinyint difficulty  enum status }
    suspects { bigint suspect_id PK  varchar name  varchar occupation }
    case_suspects { bigint case_suspect_id PK  bigint case_id FK  bigint suspect_id FK  text secret_notes  text ai_persona_prompt }
    evidence { bigint evidence_id PK  varchar name  enum category }
    case_evidence { bigint case_evidence_id PK  bigint case_id FK  bigint evidence_id FK  bigint related_case_suspect_id FK  bool is_key_evidence }
    clues { bigint clue_id PK  varchar content  enum clue_type }
    case_clues { bigint case_clue_id PK  bigint case_id FK  bigint clue_id FK  bigint required_case_evidence_id FK  tinyint hint_level }
    case_solutions { bigint solution_id PK  bigint case_id FK_UK  bigint murderer_case_suspect_id FK  text explanation }
    user_case_progress { bigint progress_id PK  bigint user_id FK  bigint case_id FK  enum status  int score  int hints_used }
    user_evidence { bigint user_evidence_id PK  bigint progress_id FK  bigint case_evidence_id FK }
    user_board_links { bigint progress_id PK_FK  bigint case_evidence_id PK_FK  bigint case_suspect_id PK_FK }
    investigation_logs { bigint log_id PK  bigint progress_id FK  enum action_type }
    dialogue_sessions { bigint session_id PK  bigint progress_id FK  bigint case_suspect_id FK }
    dialogue_messages { bigint message_id PK  bigint session_id FK  enum sender  text content }
    accusations { bigint accusation_id PK  bigint progress_id FK  bigint accused_case_suspect_id FK  bool is_correct }
    data_import_batches { bigint batch_id PK  varchar license_name  char file_sha256 UK  int rows_inserted }
    open_traffic_accidents { bigint accident_id PK  bigint batch_id FK  char record_hash UK  datetime occurred_at  varchar county }
    case_data_checks { bigint case_data_check_id PK  bigint case_id FK  tinyint check_order  enum answer_type  json query_spec  bigint unlock_case_evidence_id FK_UK }
    user_data_checks { bigint progress_id PK_FK  bigint case_data_check_id PK_FK  int attempts  varchar solved_answer }
```

## 設計重點
- **多對多以關聯表處理**：`suspects`／`evidence`／`clues` 為可重複使用的主檔，透過 `case_*` 關聯表放入案件，並在關聯表保存案件專屬欄位。
- **機密資料**：`case_solutions` 及 `case_suspects.secret_notes`、`ai_persona_prompt` 只由後端讀取，DTO 不輸出。
- **一玩家一案件一進度**：`user_case_progress` 以 `(user_id, case_id)` 唯一。
- **去重**：`open_traffic_accidents.record_hash` 唯一鍵；`data_import_batches.file_sha256` 唯一，避免同一檔案重複匯入。
- **來源追溯**：每筆事故資料保存 `batch_id`、`source_row_no`、`source_record_id`，批次保存來源網址與授權。
- **索引**：外鍵欄位、排行榜（`case_id,status,score`）、統計（年度／縣市／時段／肇因）皆有索引。
- **查證答案不存表**：`case_data_checks.query_spec` 只存「怎麼算」（統計方式＋條件，機密不輸出），答案在玩家送出時由後端即時從 `open_traffic_accidents` 計算；`case_evidence.obtained_by` 區分搜查（INVESTIGATE）與查證（DATA_CHECK）取得的證據。
- **紅線獨立成表**：一張證據可連多位嫌疑犯，`user_evidence` 一件證據只有一列，所以另建 `user_board_links`；外鍵指向 `user_evidence(progress_id, case_evidence_id)`，資料庫層就保證只能連已取得的證據。
- **封存檔案**：`cases.status = LOCKED` 只有公開摘要，沒有嫌疑犯、證據或解答資料。
- **示範玩家**：`users.is_demo` 標記排行榜示範資料，可整批移除。
- **刪除策略**：玩家與案件資料以 CASCADE 清除；主檔被引用時 RESTRICT，避免誤刪。
