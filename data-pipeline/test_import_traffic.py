"""匯入程式的單元測試（不需資料庫、不需網路）：python data-pipeline/test_import_traffic.py"""
import csv
import io
import sys
import tempfile
import unittest
from datetime import datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import import_traffic as it  # noqa: E402

HEADER = [it.COL_YEAR, "發生月份", it.COL_DATE, it.COL_TIME, it.COL_CLASS, it.COL_UNIT, it.COL_LOCATION,
          it.COL_WEATHER, it.COL_LIGHT, it.COL_ROAD, it.COL_TYPE_MAJOR, it.COL_TYPE_MINOR, it.COL_CAUSE,
          it.COL_CASUALTY, it.COL_PARTY, it.COL_LON, it.COL_LAT]


def row(date="20250101", time="033500", cls="A1", unit="南投縣政府警察局", loc="南投縣埔里鎮中山路一段172-2號前",
        cas="死亡1;受傷0", party="1", lon="121.007816", lat="23.978409", cause="左轉彎未依規定"):
    return dict(zip(HEADER, ["2025", "1", date, time, cls, unit, loc, "晴", "有照明且開啟", "省道", "車與車", "側撞",
                             cause, cas, party, lon, lat]))


def rows_from_csv(rows):
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=HEADER)
    w.writeheader()
    w.writerows(rows)
    buf.seek(0)
    return list(csv.DictReader(buf))


class ParseTest(unittest.TestCase):
    def test_datetime(self):
        self.assertEqual(it.parse_datetime("20250101", "033500"), datetime(2025, 1, 1, 3, 35))
        self.assertEqual(it.parse_datetime("20250101", "5300"), datetime(2025, 1, 1, 0, 53))  # 補 0
        self.assertIsNone(it.parse_datetime("20250230", "000000"))  # 不存在的日期
        self.assertIsNone(it.parse_datetime("20250101", "250000"))
        self.assertIsNone(it.parse_datetime("資料提供日期", "x"))

    def test_casualties(self):
        self.assertEqual(it.parse_casualties("死亡1;受傷0"), (1, 0))
        self.assertEqual(it.parse_casualties("死亡0；受傷3"), (0, 3))
        self.assertIsNone(it.parse_casualties("受傷3"))

    def test_coord_range(self):
        self.assertEqual(it.parse_coord("121.0078161", *it.LON_RANGE), 121.007816)
        self.assertIsNone(it.parse_coord("0", *it.LON_RANGE))
        self.assertIsNone(it.parse_coord("abc", *it.LAT_RANGE))

    def test_county_district(self):
        self.assertEqual(it.split_county_district("南投縣埔里鎮中山路一段"), ("南投縣", "埔里鎮"))
        self.assertEqual(it.split_county_district("臺南市安南區安吉路3段口"), ("臺南市", "安南區"))
        self.assertEqual(it.split_county_district("臺南市新市區中興街"), ("臺南市", "新市區"))
        self.assertEqual(it.split_county_district("嘉義縣阿里山鄉台18線"), ("嘉義縣", "阿里山鄉"))
        self.assertEqual(it.split_county_district("台中市西屯區台灣大道"), ("臺中市", "西屯區"))
        self.assertEqual(it.split_county_district("國道1號北向100K"), (None, None))
        self.assertEqual(it.split_county_district("臺北市中山區市民大道3段"), ("臺北市", "中山區"))
        self.assertEqual(it.split_county_district("桃園市平鎮區環南路"), ("桃園市", "平鎮區"))
        self.assertEqual(it.split_county_district("臺南市左鎮區岡子林"), ("臺南市", "左鎮區"))
        self.assertEqual(it.split_county_district("彰化縣員林市中山路"), ("彰化縣", "員林市"))
        self.assertEqual(it.split_county_district("雲林縣斗六市鎮北路"), ("雲林縣", "斗六市"))
        self.assertEqual(it.split_county_district("臺中市南屯區鎮平路"), ("臺中市", "南屯區"))
        self.assertEqual(it.split_county_district("高雄市前鎮區鎮興路"), ("高雄市", "前鎮區"))
        self.assertEqual(it.split_county_district("新北市板橋區區運路"), ("新北市", "板橋區"))
        self.assertEqual(it.split_county_district("屏東縣三地門鄉中正路"), ("屏東縣", "三地門鄉"))

    def test_clean(self):
        self.assertIsNone(it.clean("  \u3000 "))
        self.assertEqual(it.clean(" 晴\u3000"), "晴")

    def test_hash_is_deterministic(self):
        self.assertEqual(it.record_hash(("A1", 1, None)), it.record_hash(("A1", 1, None)))
        self.assertNotEqual(it.record_hash(("A1", 1)), it.record_hash(("A1", 2)))
        self.assertEqual(len(it.record_hash(("x",))), 64)


class AggregateTest(unittest.TestCase):
    def test_parties_of_one_accident_are_merged(self):
        stats = it.FileStats("t")
        acc = it.accidents_from_rows(rows_from_csv([row(party="1"), row(party="2"), row(party="3")]), stats)
        self.assertEqual(len(acc), 1)
        self.assertEqual(stats.rows_read, 3)
        self.assertEqual(acc[0].parties, {1, 2, 3})
        a = acc[0]
        self.assertEqual((a.county, a.district, a.death_count, a.injury_count), ("南投縣", "埔里鎮", 1, 0))
        self.assertEqual(a.accident_type, "車與車／側撞")
        self.assertEqual(a.source_row_no, 2)

    def test_same_time_and_place_but_repeated_party_is_a_second_accident(self):
        stats = it.FileStats("t")
        acc = it.accidents_from_rows(rows_from_csv([row(party="1"), row(party="2"), row(party="1"), row(party="2")]), stats)
        self.assertEqual(len(acc), 2)
        self.assertNotEqual(acc[0].hash, acc[1].hash)
        self.assertEqual([a.occurrence for a in acc], [0, 1])

    def test_repeated_non_first_party_stays_in_same_accident(self):
        stats = it.FileStats("t")
        data = [row(party="1"), row(party="2"), row(party="3"), row(party="3")]  # 原始資料偶有重複列
        acc = it.accidents_from_rows(rows_from_csv(data), stats)
        self.assertEqual(len(acc), 1)
        self.assertEqual(stats.notes["當事者順位重複（併入同一事故）"], 1)

    def test_different_accidents_and_reproducible_hashes(self):
        data = [row(time="033500"), row(time="033500", party="2"), row(time="120000", cls="A2", cas="死亡0;受傷2")]
        first = it.accidents_from_rows(rows_from_csv(data), it.FileStats("a"))
        again = it.accidents_from_rows(rows_from_csv(data), it.FileStats("b"))
        self.assertEqual([a.hash for a in first], [a.hash for a in again])  # 重新匯入產生相同雜湊 → 去重
        self.assertEqual([a.accident_class for a in first], ["A1", "A2"])

    def test_rejections_and_cleaning(self):
        data = [row(), row(time="999999", party="1", loc="X"), row(cas="不明", loc="Y"), row(cls="A3", loc="Z"),
                row(lon="0", lat="0", loc="臺北市中正區"), {**row(), it.COL_DATE: "資料提供日期：115年07月01日",
                                                           it.COL_YEAR: "資料提供日期：115年07月01日"}]
        stats = it.FileStats("t")
        acc = it.accidents_from_rows(rows_from_csv(data), stats)
        self.assertEqual(len(acc), 2)
        self.assertEqual(stats.rows_rejected, 4)
        self.assertEqual(stats.reasons["發生日期或時間無效"], 1)
        self.assertEqual(stats.reasons["死傷人數格式無效"], 1)
        self.assertEqual(stats.reasons["事故類別不是 A1／A2"], 1)
        self.assertEqual(stats.reasons["檔尾說明列（非資料）"], 1)
        self.assertIsNone(acc[1].latitude)
        self.assertEqual(stats.notes["座標無效或超出台灣範圍，設為空值"], 1)

    def test_long_text_is_clipped(self):
        acc = it.accidents_from_rows(rows_from_csv([row(cause="因" * 200, loc="臺北市中正區" + "路" * 300)]), it.FileStats("t"))
        self.assertEqual(len(acc[0].primary_cause), 120)
        self.assertEqual(len(acc[0].location_text), 255)


class ReportTest(unittest.TestCase):
    def test_report_files(self):
        report = {"finished_at": "2026-12-15 10:00:00", "dry_run": True, "target": 200000, "db_total": None,
                  "datasets": [{"title": "t", "agency": "內政部警政署", "page_url": "u", "download_url": "d", "dataset_id": 1}],
                  "license": {"name": "政府資料開放授權條款－第1版", "url": "https://data.gov.tw/license", "attribution": ["a"]},
                  "files": [{"name": "f.csv", "sha256": "0" * 64, "status": "DRY_RUN", "rows_read": 3, "rows_rejected": 1,
                             "accidents": 1, "inserted": 0, "duplicate": 0}],
                  "totals": {"rows_read": 3, "rows_rejected": 1, "accidents": 1, "inserted": 0, "duplicate": 0,
                             "reasons": {"x": 1}, "notes": {}}}
        with tempfile.TemporaryDirectory() as d:
            j, m = it.write_report(report, Path(d))
            text = m.read_text(encoding="utf-8")
            self.assertIn("政府資料開放授權條款－第1版", text)
            self.assertIn("合併後事故件數 | 1", text)
            self.assertTrue(j.exists())


if __name__ == "__main__":
    unittest.main()
