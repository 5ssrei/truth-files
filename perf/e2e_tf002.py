"""
TF-002 端對端測試（真實後端＋40 萬筆真實資料；AI 用模擬，不呼叫 Gemini）。

像玩家一樣：搜查 → 用「警政資料庫」查出答案 → 送出 3 題查證 → 指認；並檢查：
- 查證前不能指認；答錯不解鎖；答對解鎖證據
- 警政資料庫的回應只有統計（沒有地點、座標、事故編號），每次都附顯名聲明
- 破案前所有回應不含機密；警政資料庫查詢的耗時
結束後刪除測試帳號。用法：python perf/e2e_tf002.py
"""
import statistics
import sys
import time
import uuid
from concurrent.futures import ThreadPoolExecutor

from common import Api, cleanup_test_users, db, wait_backend

LOCATIONS = ["資料室（現場）", "研究中心大門", "評審辦公室", "許文心住處"]
SECRETS = ["你是葉宗翰", "你是鄭立誠", "600 萬預審補助", "干擾線索", "與命案無關", "擦拭獎座後", "querySpec", "query_spec",
           "\"measure\"", "hourFrom", "secretNotes", "aiPersonaPrompt"]
FORBIDDEN_IN_DB = ["location", "district", "latitude", "longitude", "accidentId", "recordHash", "occurredAt"]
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
        case = next(c for c in a.call("GET", "/cases", expect=200) if c["caseCode"] == "TF-002")
        cid = case["caseId"]
        detail = a.call("GET", f"/cases/{cid}", expect=200)
        check("案件 TF-002 已上架且有 3 題查證", detail["dataChecks"] == 3)
        pid = a.call("POST", f"/cases/{cid}/start", expect=200)["progressId"]
        locs = [l["location"] for l in a.call("GET", f"/cases/{cid}/evidence", expect=200)]
        check("地點清單不含警政資料庫", locs == LOCATIONS, "、".join(locs))
        for loc in LOCATIONS:
            a.call("POST", f"/progress/{pid}/investigate", {"location": loc}, expect=200)
        a.call("POST", f"/progress/{pid}/investigate", {"location": "警政資料庫"}, expect=404)
        check("警政資料庫的證據不能用搜查取得", record[-1]["status"] == 404)

        suspects = {s["name"]: s["caseSuspectId"] for s in a.call("GET", f"/cases/{cid}/suspects", expect=200)}
        blocked = a.call("POST", f"/progress/{pid}/accuse", {"caseSuspectId": suspects["葉宗翰"]}, expect=409)
        check("查證前不能指認", "還缺少關鍵查證" in blocked.get("message", ""), blocked.get("message", ""))

        # ---- 像玩家一樣用警政資料庫查答案 ----
        opts = a.call("GET", "/police-db/options", expect=200)
        check("選項附顯名聲明", any("政府資料開放授權條款" in s for s in opts["sources"][0]["attribution"]))
        q1 = a.call("POST", "/police-db/query", {"filter": {"year": 2025, "hourFrom": 22, "hourTo": 23}, "progressId": pid}, expect=200)
        q2 = a.call("POST", "/police-db/query", {"filter": {"year": 2025, "weather": "雨"}, "progressId": pid}, expect=200)
        q3 = a.call("POST", "/police-db/query", {"filter": {"year": 2025, "accidentClass": "A1"}, "groupBy": "PRIMARY_CAUSE",
                                                  "progressId": pid}, expect=200)
        ans1, ans2, ans3 = str(q1["accidents"]), f"{q2['sharePercent']}", q3["groups"][0]["label"]
        print(f"  警政資料庫查到：22–23 時 {q1['accidents']:,} 件；雨天 {q2['sharePercent']}%；A1 頭號肇因 {ans3}")
        db_bodies = [r["body"] for r in record if "/police-db/" in r["label"]]
        leaks = [f for b in db_bodies for f in FORBIDDEN_IN_DB if f in b]
        check("警政資料庫回應只有統計（無地點、座標、編號、精確時間）", not leaks, str(leaks[:3]))
        check("每次查詢都附顯名聲明", all("政府資料開放授權條款" in b for b in db_bodies))
        # 從資料庫找一個實際只有 1～2 件的條件（縣市＋A1＋天候），確認 API 只說「少於 3 件」
        conn = db()
        with conn.cursor() as cur:
            cur.execute("""SELECT county, weather, COUNT(*) n FROM open_traffic_accidents
                           WHERE occurred_year = 2025 AND accident_class = 'A1' AND county IS NOT NULL AND weather IS NOT NULL
                           GROUP BY county, weather HAVING n BETWEEN 1 AND 2 ORDER BY county, weather LIMIT 1""")
            county, weather, n = cur.fetchone()
        conn.close()
        small = a.call("POST", "/police-db/query", {"filter": {"year": 2025, "accidentClass": "A1", "county": county,
                                                               "weather": weather}}, expect=200)
        check("1～2 件時只顯示「少於 3 件」", small["suppressed"] and small["accidents"] is None and small["deaths"] is None,
              f"{county}・A1・{weather}：實際 {n} 件，API 回傳" + ("少於 3 件" if small["suppressed"] else f" {small['accidents']} 件"))
        zero = a.call("POST", "/police-db/query", {"filter": {"year": 2025, "accidentClass": "A1", "county": "連江縣"}}, expect=200)
        check("0 件照常顯示 0（不指向任何事故）", zero["accidents"] == 0 and not zero["suppressed"])

        dc = a.call("GET", f"/progress/{pid}/data-checks", expect=200)
        ids = [c["checkId"] for c in dc["checks"]]
        wrong = a.call("POST", f"/progress/{pid}/data-checks/{ids[0]}", {"answer": "60000"}, expect=200)
        check("答錯不解鎖、不透露答案", not wrong["correct"] and wrong["unlockedEvidence"] is None and wrong["solvedAnswer"] is None)
        r1 = a.call("POST", f"/progress/{pid}/data-checks/{ids[0]}", {"answer": ans1}, expect=200)
        r2 = a.call("POST", f"/progress/{pid}/data-checks/{ids[1]}", {"answer": ans2}, expect=200)
        r3 = a.call("POST", f"/progress/{pid}/data-checks/{ids[2]}", {"answer": ans3}, expect=200)
        check("用警政資料庫查到的答案通過 3 題查證", r1["correct"] and r2["correct"] and r3["correct"] and r3["completed"] == 3,
              f"{r1['solvedAnswer']}；{r2['solvedAnswer']}；{r3['solvedAnswer']}")
        inv = a.call("GET", f"/progress/{pid}/inventory", expect=200)
        check("查證解鎖 3 件證據（背包共 14 件）", len(inv) == 14)

        leaks = [(f, r["label"]) for r in record for f in SECRETS if f in r["body"]]
        check(f"破案前 {len(record)} 個回應不含機密", not leaks, str(leaks[:3]))
        res = a.call("POST", f"/progress/{pid}/accuse", {"caseSuspectId": suspects["葉宗翰"], "reasoning": "報告數字造假"}, expect=200)
        check("正確指認葉宗翰，滿分 1000", res["correct"] and res["scoreAwarded"] == 1000, f"{res['scoreAwarded']} 分")

        # ---- 警政資料庫查詢耗時（20 位玩家同時、各 10 次不同條件）----
        users = []
        for i in range(20):
            u = Api()
            u.register(f"e2e_{tag}_{i}")
            users.append(u)
        combos = [
            {"filter": {"year": 2025, "accidentClass": "A1"}, "groupBy": "PRIMARY_CAUSE"},
            {"filter": {"month": 3, "weather": "雨"}},
            {"filter": {"roadType": "市區道路", "accidentType": "車與車／追撞"}, "groupBy": "COUNTY"},
            {"filter": {}, "groupBy": "ACCIDENT_TYPE"},
            {"filter": {"county": "臺北市", "hourFrom": 0, "hourTo": 5}, "groupBy": "HOUR"},
            {"filter": {"year": 2025}, "groupBy": "MONTH"},
            {"filter": {"weather": "雨", "accidentClass": "A1"}, "groupBy": "COUNTY"},
            {"filter": {"primaryCause": "酒醉(後)駕駛"}, "groupBy": "HOUR"},
            {"filter": {"county": "高雄市", "roadType": "省道"}, "groupBy": "WEATHER"},
            {"filter": {}, "groupBy": "ROAD_TYPE"},
        ]

        def run(u):
            out = []
            for c in combos:
                t0 = time.perf_counter()
                u.call("POST", "/police-db/query", c, expect=200)
                out.append((time.perf_counter() - t0) * 1000)
            return out

        with ThreadPoolExecutor(20) as ex:
            ms = sorted(t for lst in ex.map(run, users) for t in lst)
        p95 = ms[int(0.95 * (len(ms) - 1))]
        check("警政資料庫 20 人同時查詢 P95 < 500 ms", p95 < 500,
              f"{len(ms)} 次，中位數 {statistics.median(ms):.0f} ms、P95 {p95:.0f} ms、最慢 {ms[-1]:.0f} ms")
    except AssertionError as e:
        check("流程中斷", False, str(e))
    finally:
        print(f"清理測試帳號：{cleanup_test_users(('e2e_',))} 個")
    failed = [c for c in checks if not c[1]]
    print(f"\nTF-002 端對端：{len(checks) - len(failed)}/{len(checks)} 項通過")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
