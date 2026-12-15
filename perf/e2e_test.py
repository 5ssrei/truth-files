"""
端對端流程測試（Phase 8）：真實後端（AI_PROVIDER=mock）＋ Docker MySQL（含 TF-001 與 40 萬筆公開資料）。

註冊 → 登入 → 開案 → 搜查 4 地點 → 提示 → 審問（含出示證據）→ AI 證據分析 → 錯誤指認 → 正確指認
→ 解答 → 排行榜 → 個人資料 → 交通統計；並檢查：破案前所有回應不含機密、他人無法存取、未登入回 401。
結束後刪除測試帳號。用法：python perf/e2e_test.py
"""
import sys
import uuid

from common import SECRET_FRAGMENTS, Api, cleanup_test_users, db, wait_backend

LOCATIONS = ["事故現場（路口）", "振宇貨運倉庫", "公司辦公室", "林家"]
checks = []


def check(name, ok, detail=""):
    checks.append((name, bool(ok), detail))
    print(("✔ " if ok else "✘ ") + name + (f"（{detail}）" if detail else ""))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    if not wait_backend():
        print("後端沒有回應（localhost:8080）")
        return 2
    record = []
    tag = uuid.uuid4().hex[:6]
    try:
        a = Api(record=record)
        a.register(f"e2e_{tag}")
        login = a.call("POST", "/auth/login", {"username": f"e2e_{tag}", "password": "password123"}, expect=200)
        check("註冊與登入", login.get("token"))

        cases = a.call("GET", "/cases", expect=200)
        tf = next(c for c in cases if c["caseCode"] == "TF-001")
        cid = tf["caseId"]
        a.call("GET", f"/cases/{cid}", expect=200)
        suspects = a.call("GET", f"/cases/{cid}/suspects", expect=200)
        check("案件與嫌疑犯", len(suspects) == 4, f"{len(suspects)} 位")

        p = a.call("POST", f"/cases/{cid}/start", expect=200)
        pid = p["progressId"]
        check("開始案件（冪等）", a.call("POST", f"/cases/{cid}/start", expect=200)["progressId"] == pid)

        hint = a.call("POST", f"/progress/{pid}/hint", expect=200)
        check("提示", hint.get("content"), "第 1 則")

        total = 0
        for loc in LOCATIONS:
            total += len(a.call("POST", f"/progress/{pid}/investigate", {"location": loc}, expect=200)["newlyCollected"])
        inv = a.call("GET", f"/progress/{pid}/inventory", expect=200)
        check("搜查 4 地點取得 12 件證據", total == 12 and len(inv) == 12, f"{total}")
        again = a.call("POST", f"/progress/{pid}/investigate", {"location": LOCATIONS[0]}, expect=200)
        check("重複搜查不會重複取得", len(again["newlyCollected"]) == 0)

        by_name = {s["name"]: s["caseSuspectId"] for s in suspects}
        ev = {e["name"]: e["caseEvidenceId"] for e in inv}
        t1 = a.call("POST", f"/progress/{pid}/dialogue", {"caseSuspectId": by_name["王建國"], "message": "你昨晚在哪？"}, expect=200)
        t2 = a.call("POST", f"/progress/{pid}/dialogue", {"caseSuspectId": by_name["周志豪"], "message": "這是什麼？",
                                                          "presentedEvidenceId": ev["門禁刷卡紀錄"]}, expect=200)
        hist = a.call("GET", f"/progress/{pid}/dialogue/{by_name['周志豪']}", expect=200)
        check("審問（模擬 AI）與出示證據", t1["reply"]["content"] and t2["question"]["content"].startswith("〔出示證據")
              and [m["sender"] for m in hist["messages"]] == ["PLAYER", "SUSPECT"])
        an = a.call("POST", f"/progress/{pid}/analyze", {"caseEvidenceIds": [ev["死者的手機"], ev["門禁刷卡紀錄"]]}, expect=200)
        check("AI 證據分析（模擬 AI）", an["analysis"] and an["analysesLeft"] == 4)

        a.call("GET", f"/progress/{pid}/solution", expect=409)
        check("破案前不能看解答", record[-1]["status"] == 409)

        # 他人與未登入
        other = Api(record=record)
        other.register(f"e2e_{tag}x")
        other.call("GET", f"/progress/{pid}", expect=404)
        other.call("POST", f"/progress/{pid}/dialogue", {"caseSuspectId": by_name["周志豪"], "message": "hi"}, expect=404)
        Api(record=record).call("GET", "/me", expect=401)
        check("他人進度回 404、未登入回 401", True)

        conn = db()
        with conn.cursor() as cur:
            cur.execute("SELECT murderer_case_suspect_id FROM case_solutions WHERE case_id=%s", (cid,))
            murderer = cur.fetchone()[0]
        conn.close()
        wrong = next(v for v in by_name.values() if v != murderer)

        before_solved = [r["body"] for r in record]
        leaks = [(f, r["label"]) for r in record for f in SECRET_FRAGMENTS if f in r["body"]]
        check(f"破案前 {len(before_solved)} 個回應不含機密", not leaks, str(leaks[:3]) if leaks else "")

        w = a.call("POST", f"/progress/{pid}/accuse", {"caseSuspectId": wrong, "reasoning": "猜錯"}, expect=200)
        check("錯誤指認：不揭露答案", not w["correct"] and w.get("solution") is None and w["attemptsLeft"] == 2)
        r = a.call("POST", f"/progress/{pid}/accuse", {"caseSuspectId": murderer, "reasoning": "門禁紀錄與兇器"}, expect=200)
        # 500 + 500 − 1 提示×50 − 1 錯誤×100 = 850
        check("正確指認與計分", r["correct"] and r["scoreAwarded"] == 850, f"{r['scoreAwarded']} 分")
        sol = a.call("GET", f"/progress/{pid}/solution", expect=200)
        check("破案後可看解答", sol["murdererName"] == "周志豪")
        a.call("POST", f"/progress/{pid}/dialogue", {"caseSuspectId": wrong, "message": "還有嗎"}, expect=409)
        check("破案後不能再審問", record[-1]["status"] == 409)

        board = a.call("GET", f"/leaderboard?caseId={cid}&limit=50", expect=200)
        me = a.call("GET", "/me", expect=200)
        check("排行榜與個人紀錄", any(x["displayName"] == f"e2e_{tag}" for x in board) and me["username"] == f"e2e_{tag}")

        stats = a.call("GET", "/stats/traffic", expect=200)
        conn = db()
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM open_traffic_accidents")
            n = cur.fetchone()[0]
        conn.close()
        src = stats["sources"][0] if stats.get("sources") else {}
        check("交通統計數字與資料庫一致", stats["totalRows"] == n, f"{n:,} 筆")
        check("交通統計附來源與顯名聲明", src.get("licenseName") == "政府資料開放授權條款－第1版"
              and any("內政部警政署" in s for s in src.get("attribution", [])))

        bad = [r for r in record if r["status"] >= 500 or r["status"] == 0]
        check("沒有任何 5xx 或連線錯誤", not bad, str([b["label"] for b in bad]))
    except AssertionError as e:
        check("流程中斷", False, str(e))
    finally:
        removed = cleanup_test_users(("e2e_",))
        print(f"清理測試帳號：{removed} 個")

    failed = [c for c in checks if not c[1]]
    print(f"\n端對端：{len(checks) - len(failed)}/{len(checks)} 項通過，共 {len(record)} 次 API 呼叫")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
