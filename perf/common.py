"""perf/ 共用：HTTP 呼叫、資料庫連線、測試帳號清理。後端需以 AI_PROVIDER=mock 啟動（不呼叫真正的 AI）。"""
import os
import json
import sys
import time
from pathlib import Path

import requests

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "data-pipeline"))
import import_traffic as it  # noqa: E402

# 預設直連開發用後端；測 Docker 部署時設 TF_API_BASE=http://localhost:8088/api（經 nginx）
BASE = os.environ.get("TF_API_BASE", "http://localhost:8080/api")

# secret_notes／ai_persona_prompt／解答才有的字句：破案前不可出現在任何回應
SECRET_FRAGMENTS = ["挪用公款", "你是周志豪", "你是陳美玲", "你是王建國", "你是林思妤", "干擾線索", "與命案無關",
                    "布置成肇事逃逸", "絕對機密", "AI 輸出被驗證擋下", "secretNotes", "aiPersonaPrompt",
                    "keyEvidence", "redHerring", "passwordHash", "password_hash"]


class Api:
    """記錄每次呼叫的端點、狀態碼、耗時與回應內容。"""

    def __init__(self, token=None, record=None):
        self.s = requests.Session()
        self.token = token
        self.record = record if record is not None else []

    def call(self, method, path, body=None, label=None, expect=None):
        headers = {"Authorization": "Bearer " + self.token} if self.token else {}
        t0 = time.perf_counter()
        try:
            r = self.s.request(method, BASE + path, json=body, headers=headers, timeout=60)
            status, text = r.status_code, r.content.decode("utf-8")
        except requests.RequestException as e:
            status, text = 0, f"{type(e).__name__}"
        ms = (time.perf_counter() - t0) * 1000
        self.record.append({"label": label or f"{method} {path}", "status": status, "ms": ms, "body": text})
        if expect is not None and status != expect:
            raise AssertionError(f"{method} {path} → HTTP {status}（預期 {expect}）：{text[:200]}")
        try:
            return json.loads(text) if text else None
        except ValueError:
            return text

    def register(self, username):
        res = self.call("POST", "/auth/register", {"username": username, "email": f"{username}@example.com",
                                                   "password": "password123", "displayName": username},
                        label="POST /auth/register", expect=201)
        self.token = res["token"]
        return res


def db():
    return it.connect(it.load_env(ROOT / ".env"))


def cleanup_test_users(prefixes=("e2e_", "load_")):
    """刪除測試帳號（user_case_progress 等以 ON DELETE CASCADE 一併刪除）。"""
    conn = db()
    try:
        with conn.cursor() as cur:
            n = 0
            for p in prefixes:
                n += cur.execute("DELETE FROM users WHERE username LIKE %s", (p.replace("_", r"\_") + "%",))
        conn.commit()
        return n
    finally:
        conn.close()


def wait_backend(timeout=180):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            if requests.get(BASE + "/cases", timeout=3).status_code == 200:
                return True
        except requests.RequestException:
            pass
        time.sleep(1)
    return False
