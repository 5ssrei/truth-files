"""
API 負載測試（Phase 8）：N 個虛擬玩家同時使用 D 秒，量每個端點的中位數、P95 與錯誤率；
另測同一玩家同時送出多次搜查／指認，確認不會重複取得證據或重複計分。

後端需以 AI_PROVIDER=mock 啟動（不呼叫真正的 Gemini）。測試帳號（load_ 開頭）結束後刪除。
用法：python perf/load_test.py [--users 50] [--duration 60]
"""
import argparse
import random
import statistics
import sys
import threading
import time
import uuid
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

from common import ROOT, Api, cleanup_test_users, db, wait_backend

LOCATIONS = ["事故現場（路口）", "振宇貨運倉庫", "公司辦公室", "林家"]
P95_LIMIT_MS = 500
# BCrypt 刻意耗時（防暴力破解），登入／註冊另列，不套用一般 API 標準
AUTH_LABELS = {"POST /auth/register", "POST /auth/login"}


def pct(values, p):
    v = sorted(values)
    return v[min(len(v) - 1, int(round(p / 100 * (len(v) - 1))))]


def player(idx, deadline, record, case_id, lock, delay=0.0):
    time.sleep(delay)
    rec = []
    api = Api(record=rec)
    name = f"load_{uuid.uuid4().hex[:8]}"
    try:
        api.register(name)
        api.call("POST", "/auth/login", {"username": name, "password": "password123"}, label="POST /auth/login")
        pid = api.call("POST", f"/cases/{case_id}/start", label="POST /cases/{id}/start")["progressId"]
        suspects = api.call("GET", f"/cases/{case_id}/suspects", label="GET /cases/{id}/suspects")
        loc_i = 0
        while time.time() < deadline:
            action = random.random()
            if action < 0.20:
                api.call("GET", "/cases", label="GET /cases")
            elif action < 0.35:
                api.call("GET", f"/cases/{case_id}", label="GET /cases/{id}")
            elif action < 0.50:
                api.call("GET", "/stats/traffic", label="GET /stats/traffic")
            elif action < 0.62:
                api.call("POST", f"/progress/{pid}/investigate", {"location": LOCATIONS[loc_i % 4]},
                         label="POST /progress/{id}/investigate")
                loc_i += 1
            elif action < 0.72:
                api.call("GET", f"/progress/{pid}/inventory", label="GET /progress/{id}/inventory")
            elif action < 0.80:
                api.call("GET", "/leaderboard?limit=20", label="GET /leaderboard")
            elif action < 0.87:
                api.call("GET", f"/progress/{pid}", label="GET /progress/{id}")
            elif action < 0.94:
                api.call("GET", "/me", label="GET /me")
            else:
                s = random.choice(suspects)["caseSuspectId"]
                api.call("GET", f"/progress/{pid}/dialogue/{s}", label="GET /progress/{id}/dialogue/{sid}")
            time.sleep(random.uniform(0.05, 0.25))  # 玩家思考時間
    except Exception as e:  # noqa: BLE001  記錄後繼續統計
        rec.append({"label": "player-crash", "status": 0, "ms": 0, "body": repr(e)})
    with lock:
        record.extend(rec)


def race_test(case_id, burst=10):
    """同一玩家同時送出 burst 次相同搜查與 burst 次正確指認。"""
    results = []
    api = Api()
    name = f"load_race_{uuid.uuid4().hex[:6]}"
    api.register(name)
    pid = api.call("POST", f"/cases/{case_id}/start")["progressId"]

    def inv(_):
        a = Api(token=api.token)
        return a.call("POST", f"/progress/{pid}/investigate", {"location": LOCATIONS[0]})

    with ThreadPoolExecutor(burst) as ex:
        res = list(ex.map(inv, range(burst)))
    got = sum(len(r["newlyCollected"]) for r in res if isinstance(r, dict))
    conn = db()
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*), COUNT(DISTINCT case_evidence_id) FROM user_evidence WHERE progress_id=%s", (pid,))
        rows, distinct = cur.fetchone()
        cur.execute("SELECT murderer_case_suspect_id FROM case_solutions WHERE case_id=%s", (case_id,))
        murderer = cur.fetchone()[0]
    conn.close()
    results.append(("同時 10 次搜查同一地點", got == 3 and rows == 3 and distinct == 3,
                    f"回應合計取得 {got} 件；資料庫 {rows} 列（不重複 {distinct}）；應為 3"))

    def accuse(_):
        a = Api(token=api.token, record=[])
        a.call("POST", f"/progress/{pid}/accuse", {"caseSuspectId": murderer, "reasoning": "race"})
        return a.record[0]["status"], a.record[0]["body"]

    with ThreadPoolExecutor(burst) as ex:
        acc = list(ex.map(accuse, range(burst)))
    statuses = sorted(s for s, _ in acc)
    awarded = [b for s, b in acc if s == 200 and '"scoreAwarded":' in b and '"scoreAwarded":0' not in b]
    conn = db()
    with conn.cursor() as cur:
        cur.execute("SELECT score, status FROM user_case_progress WHERE progress_id=%s", (pid,))
        score, status = cur.fetchone()
        cur.execute("SELECT COUNT(*) FROM accusations WHERE progress_id=%s", (pid,))
        n_acc = cur.fetchone()[0]
        cur.execute("SELECT COALESCE(SUM(p.score),0) FROM user_case_progress p JOIN users u ON u.user_id=p.user_id "
                    "WHERE u.username=%s", (name,))
        total = cur.fetchone()[0]
    conn.close()
    results.append(("同時 10 次正確指認", len(awarded) == 1 and n_acc == 1 and status == "SOLVED"
                    and int(total) == int(score) and 0 not in statuses and not any(s >= 500 for s in statuses),
                    f"HTTP {dict((s, statuses.count(s)) for s in set(statuses))}；給分回應 {len(awarded)} 次；"
                    f"指認紀錄 {n_acc} 筆；進度分數 {score}、排行榜計分合計 {total}"))
    return results


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--users", type=int, default=50)
    ap.add_argument("--duration", type=int, default=60)
    ap.add_argument("--ramp", type=float, default=0, help="幾秒內陸續進場（0 = 全部同時）")
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    if not wait_backend():
        print("後端沒有回應（localhost:8080）")
        return 2
    case_id = next(c["caseId"] for c in Api().call("GET", "/cases") if c["caseCode"] == "TF-001")
    Api().call("GET", "/stats/traffic")  # 讓統計快取先建立（第一次重算另外記錄）

    record, lock = [], threading.Lock()
    print(f"負載：{args.users} 人同時、{args.duration} 秒 …")
    t0 = time.time()
    deadline = t0 + args.duration
    threads = [threading.Thread(target=player, args=(i, deadline, record, case_id, lock, i * args.ramp / args.users)) for i in range(args.users)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    elapsed = time.time() - t0
    try:
        race = race_test(case_id)
    finally:
        removed = cleanup_test_users(("load_",))

    by = defaultdict(list)
    for r in record:
        by[r["label"]].append(r)
    lines = [f"# API 負載測試（{datetime.now():%Y-%m-%d %H:%M:%S}）", "",
             f"- {args.users} 個虛擬玩家同時使用 {elapsed:.0f} 秒（{'全部同一時間進場' if not args.ramp else f'{args.ramp:.0f} 秒內陸續進場'}），每次操作間隔 0.05～0.25 秒；AI 為模擬（不呼叫 Gemini）",
             f"- 共 {len(record):,} 次請求，約 {len(record) / elapsed:.0f} 次/秒；測試帳號 {removed} 個已刪除", "",
             "| 端點 | 次數 | 錯誤 | 中位數 ms | P95 ms | 最慢 ms | 標準 |", "|---|---:|---:|---:|---:|---:|---|"]
    total_err = 0
    general_fail = []
    for label in sorted(by, key=lambda k: -len(by[k])):
        rs = by[label]
        ms = [r["ms"] for r in rs]
        err = sum(1 for r in rs if r["status"] == 0 or r["status"] >= 500
                  or (r["status"] >= 400 and label != "player-crash"))
        total_err += err
        p95 = pct(ms, 95)
        if label in AUTH_LABELS:
            std = "另列（BCrypt）"
        else:
            ok = p95 < P95_LIMIT_MS and err == 0
            std = f"P95 < {P95_LIMIT_MS}：{'通過' if ok else '未通過'}"
            if not ok:
                general_fail.append(label)
        lines.append(f"| {label} | {len(rs)} | {err} | {statistics.median(ms):.0f} | {p95:.0f} | {max(ms):.0f} | {std} |")
    rate = total_err / max(1, len(record)) * 100
    lines += ["", f"- 錯誤率：{total_err}/{len(record)} = {rate:.2f}%（標準 0%）", "", "## 同時重複送出", "",
              "| 測試 | 結果 | 說明 |", "|---|---|---|"]
    for name, ok, detail in race:
        lines.append(f"| {name} | {'通過' if ok else '未通過'} | {detail} |")
    errs = [r for r in record if r["status"] == 0 or r["status"] >= 400]
    if errs:
        lines += ["", "## 錯誤樣本", ""] + [f"- {e['label']} → {e['status']}：{e['body'][:200]}" for e in errs[:10]]
    out = ROOT / "perf" / "results" / f"load_{'burst' if not args.ramp else 'ramp'}_{datetime.now():%Y%m%d_%H%M%S}.md"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    print(f"\n報告：perf/results/{out.name}")
    passed = rate == 0 and not general_fail and all(ok for _, ok, _ in race)
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
