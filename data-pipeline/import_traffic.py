"""
警政署 A1／A2 傷亡道路交通事故資料匯入程式（Phase 7）。

流程：下載（可略過）→ 計算 SHA-256 → 逐檔讀取 CSV → 清洗 → 將「當事者列」合併為「事故」
→ 以 record_hash 去重 → 分批寫入 open_traffic_accidents → 產生匯入報告。

原始資料每列是一位當事者（同一事故有多列），open_traffic_accidents 每列是一件事故，
所以先依事故欄位分組合併，不會把同一事故算成多筆。

用法（在專案根目錄）：
    python data-pipeline/import_traffic.py --download      # 下載後匯入
    python data-pipeline/import_traffic.py                 # 使用已下載的檔案
    python data-pipeline/import_traffic.py --dry-run       # 只清洗與統計，不寫入資料庫

資料庫連線讀取專案根目錄 .env（DB_HOST、DB_PORT、MYSQL_DATABASE、MYSQL_USER、MYSQL_PASSWORD），
密碼不會印出或寫入報告。
"""

import argparse
import csv
import hashlib
import io
import json
import os
import re
import sys
import time
import zipfile
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path
from typing import Dict, Iterable, Iterator, List, Optional, Tuple

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

# ---------------------------------------------------------------- 欄位名稱（114 年資料集表頭）
COL_YEAR = "發生年度"
COL_DATE = "發生日期"
COL_TIME = "發生時間"
COL_CLASS = "事故類別名稱"
COL_UNIT = "處理單位名稱警局層"
COL_LOCATION = "發生地點"
COL_WEATHER = "天候名稱"
COL_LIGHT = "光線名稱"
COL_ROAD = "道路類別-第1當事者-名稱"
COL_TYPE_MAJOR = "事故類型及型態大類別名稱"
COL_TYPE_MINOR = "事故類型及型態子類別名稱"
COL_CAUSE = "肇因研判子類別名稱-主要"
COL_CASUALTY = "死亡受傷人數"
COL_PARTY = "當事者順位"
COL_LON = "經度"
COL_LAT = "緯度"
REQUIRED_COLUMNS = [COL_DATE, COL_TIME, COL_CLASS, COL_UNIT, COL_LOCATION, COL_CASUALTY, COL_PARTY, COL_LON, COL_LAT]

# 台灣（含金門、馬祖、東沙、蘭嶼）大致範圍；超出者座標設為空值，不丟棄事故
LON_RANGE = (114.0, 124.0)
LAT_RANGE = (20.0, 27.0)

COUNTIES = {
    "臺北市", "新北市", "桃園市", "臺中市", "臺南市", "高雄市", "基隆市", "新竹市", "嘉義市",
    "新竹縣", "苗栗縣", "彰化縣", "南投縣", "雲林縣", "嘉義縣", "屏東縣", "宜蘭縣", "花蓮縣",
    "臺東縣", "澎湖縣", "金門縣", "連江縣",
}
DISTRICT_SUFFIX = "區鄉鎮市"
# 名稱中間就含有區鄉鎮市字的鄉鎮市區（全國只有這 4 個），其餘一律取最短的名稱
DISTRICTS_WITH_INNER_SUFFIX = {("臺南市", "新市區"), ("桃園市", "平鎮區"), ("臺南市", "左鎮區"), ("高雄市", "前鎮區")}
CASUALTY_RE = re.compile(r"^\s*死亡\s*(\d+)\s*[;；]\s*受傷\s*(\d+)\s*$")
CSV_NAME_RE = re.compile(r"(A[12])交通事故資料")

# 資料表欄位長度
MAXLEN = {"county": 20, "district": 30, "location_text": 255, "weather": 30, "light": 30,
          "road_type": 50, "accident_type": 80, "primary_cause": 120, "source_record_id": 100}


# ---------------------------------------------------------------- 清洗

def clean(value: Optional[str]) -> Optional[str]:
    """去除前後空白（含全形空白）；空字串回傳 None。"""
    if value is None:
        return None
    v = value.replace("　", " ").strip()
    return v or None


def clip(value: Optional[str], name: str) -> Optional[str]:
    if value is None:
        return None
    limit = MAXLEN[name]
    return value if len(value) <= limit else value[:limit]


def parse_datetime(date_s: Optional[str], time_s: Optional[str]) -> Optional[datetime]:
    """發生日期 YYYYMMDD ＋ 發生時間 HHMMSS（不足 6 位補 0）。無效回傳 None。"""
    if not date_s or not time_s or not date_s.isdigit() or not time_s.isdigit():
        return None
    if len(date_s) != 8 or len(time_s) > 6:
        return None
    try:
        return datetime.strptime(date_s + time_s.zfill(6), "%Y%m%d%H%M%S")
    except ValueError:
        return None


def parse_casualties(s: Optional[str]) -> Optional[Tuple[int, int]]:
    """「死亡1;受傷0」→ (1, 0)。"""
    if not s:
        return None
    m = CASUALTY_RE.match(s)
    if not m:
        return None
    return int(m.group(1)), int(m.group(2))


def parse_coord(s: Optional[str], lo: float, hi: float) -> Optional[float]:
    if not s:
        return None
    try:
        v = float(s)
    except ValueError:
        return None
    return round(v, 6) if lo <= v <= hi else None


def split_county_district(location: Optional[str]) -> Tuple[Optional[str], Optional[str]]:
    """從發生地點取出縣市與鄉鎮市區，例如「南投縣埔里鎮中山路…」→（南投縣, 埔里鎮）。
    一律取最短的「1～3 字＋區鄉鎮市」，避免把路名開頭（如「斗六市鎮北路」「中山區市民大道」）讀進來；
    名稱中間含區鄉鎮市字的 4 個例外（新市區、平鎮區、左鎮區、前鎮區）另外判斷。"""
    if not location:
        return None, None
    loc = location.replace("台", "臺")
    county = loc[:3]
    if county not in COUNTIES:
        return None, None
    rest = loc[3:]
    for n in range(1, 4):
        cand = rest[: n + 1]
        if len(cand) == n + 1 and cand[-1] in DISTRICT_SUFFIX:
            longer = rest[: n + 2]
            if (county, longer) in DISTRICTS_WITH_INNER_SUFFIX:
                return county, longer
            return county, cand
    return county, None


def record_hash(fields: Iterable[object]) -> str:
    """事故關鍵欄位的 SHA-256（去重用）。"""
    text = "|".join("" if f is None else str(f) for f in fields)
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


# ---------------------------------------------------------------- 當事者列 → 事故

@dataclass
class Accident:
    accident_class: str
    occurred_at: datetime
    unit: str
    location_text: Optional[str]
    county: Optional[str]
    district: Optional[str]
    latitude: Optional[float]
    longitude: Optional[float]
    death_count: int
    injury_count: int
    weather: Optional[str]
    light: Optional[str]
    road_type: Optional[str]
    accident_type: Optional[str]
    primary_cause: Optional[str]
    source_row_no: int
    key: tuple
    occurrence: int = 0
    parties: set = field(default_factory=set)

    @property
    def hash(self) -> str:
        return record_hash(self.key + (self.occurrence,))


@dataclass
class FileStats:
    name: str
    sha256: str = ""
    rows_read: int = 0          # 資料列（當事者列），不含表頭
    rows_rejected: int = 0      # 無法使用的當事者列（含檔尾說明列）
    accidents: int = 0          # 合併後的事故件數
    inserted: int = 0
    duplicate: int = 0
    reasons: Counter = field(default_factory=Counter)
    notes: Counter = field(default_factory=Counter)


def accidents_from_rows(rows: Iterable[Dict[str, str]], stats: FileStats) -> List[Accident]:
    """把當事者列合併為事故。

    事故鍵：類別、發生日期時間、處理警局、發生地點、經緯度、死傷人數。
    同鍵的列若當事者順位又從 1 開始，視為另一件（同時同地的不同事故），以 occurrence（同鍵第幾件）區分，
    雜湊也因此不同。原始資料偶有同一事故的順位重複（例如完全相同的列），仍併入同一事故並記錄。"""
    by_key: Dict[tuple, List[Accident]] = defaultdict(list)
    out: List[Accident] = []
    for line_no, row in enumerate(rows, start=2):  # 第 1 行是表頭
        stats.rows_read += 1
        first = clean(row.get(COL_DATE)) or clean(row.get(COL_YEAR)) or ""
        if not first[:1].isdigit():
            stats.rows_rejected += 1
            stats.reasons["檔尾說明列（非資料）"] += 1
            continue
        cls = clean(row.get(COL_CLASS))
        if cls not in ("A1", "A2"):
            stats.rows_rejected += 1
            stats.reasons["事故類別不是 A1／A2"] += 1
            continue
        when = parse_datetime(clean(row.get(COL_DATE)), clean(row.get(COL_TIME)))
        if when is None:
            stats.rows_rejected += 1
            stats.reasons["發生日期或時間無效"] += 1
            continue
        cas = parse_casualties(clean(row.get(COL_CASUALTY)))
        if cas is None:
            stats.rows_rejected += 1
            stats.reasons["死傷人數格式無效"] += 1
            continue
        party_s = clean(row.get(COL_PARTY))
        if not party_s or not party_s.isdigit():
            stats.rows_rejected += 1
            stats.reasons["當事者順位無效"] += 1
            continue
        party = int(party_s)
        unit = clean(row.get(COL_UNIT)) or ""
        location = clean(row.get(COL_LOCATION))
        lon_raw, lat_raw = clean(row.get(COL_LON)), clean(row.get(COL_LAT))
        lon = parse_coord(lon_raw, *LON_RANGE)
        lat = parse_coord(lat_raw, *LAT_RANGE)

        key = (cls, when.strftime("%Y%m%d%H%M%S"), unit, location, lon_raw, lat_raw, cas[0], cas[1])
        group = by_key[key]
        if group and (party != 1 or 1 not in group[-1].parties):
            if party in group[-1].parties:
                stats.notes["當事者順位重複（併入同一事故）"] += 1
            group[-1].parties.add(party)  # 同一事故的另一位當事者
            continue

        if (lon_raw or lat_raw) and (lon is None or lat is None):
            stats.notes["座標無效或超出台灣範圍，設為空值"] += 1
            lon = lat = None
        county, district = split_county_district(location)
        if county is None:
            stats.notes["無法從發生地點判斷縣市"] += 1
        major, minor = clean(row.get(COL_TYPE_MAJOR)), clean(row.get(COL_TYPE_MINOR))
        acc_type = "／".join(x for x in (major, minor) if x) or None
        acc = Accident(
            accident_class=cls, occurred_at=when, unit=unit,
            location_text=clip(location, "location_text"),
            county=clip(county, "county"), district=clip(district, "district"),
            latitude=lat, longitude=lon, death_count=cas[0], injury_count=cas[1],
            weather=clip(clean(row.get(COL_WEATHER)), "weather"),
            light=clip(clean(row.get(COL_LIGHT)), "light"),
            road_type=clip(clean(row.get(COL_ROAD)), "road_type"),
            accident_type=clip(acc_type, "accident_type"),
            primary_cause=clip(clean(row.get(COL_CAUSE)), "primary_cause"),
            source_row_no=line_no, key=key, occurrence=len(group), parties={party},
        )
        if acc.occurrence > 0:
            stats.notes["同時同地的另一件事故（以序號區分）"] += 1
        group.append(acc)
        out.append(acc)
    stats.accidents = len(out)
    return out


# ---------------------------------------------------------------- 檔案

def zip_member_name(info: zipfile.ZipInfo) -> str:
    """ZIP 內檔名：未標 UTF-8 時為 Big5（cp950）編碼。"""
    if info.flag_bits & 0x800:
        return info.filename
    try:
        return info.filename.encode("cp437").decode("cp950")
    except (UnicodeEncodeError, UnicodeDecodeError):
        return info.filename


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_member(z: zipfile.ZipFile, info: zipfile.ZipInfo) -> str:
    h = hashlib.sha256()
    with z.open(info) as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def csv_members(z: zipfile.ZipFile) -> List[Tuple[str, zipfile.ZipInfo]]:
    items = [(zip_member_name(i), i) for i in z.infolist() if not i.is_dir()]
    data = [(n, i) for n, i in items if n.lower().endswith(".csv") and CSV_NAME_RE.search(n)]

    def order(item):
        name = item[0]
        cls = CSV_NAME_RE.search(name).group(1)
        m = re.search(r"_(\d+)\.csv$", name)
        return cls, int(m.group(1)) if m else 0

    return sorted(data, key=order)


def read_rows(z: zipfile.ZipFile, info: zipfile.ZipInfo) -> Iterator[Dict[str, str]]:
    with z.open(info) as raw:
        text = io.TextIOWrapper(raw, encoding="utf-8-sig", newline="")
        reader = csv.DictReader(text)
        missing = [c for c in REQUIRED_COLUMNS if c not in (reader.fieldnames or [])]
        if missing:
            raise ValueError("缺少必要欄位：" + "、".join(missing))
        yield from reader


def download(url: str, dest: Path) -> None:
    import requests

    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(dest.suffix + ".part")
    with requests.get(url, stream=True, timeout=120, headers={"User-Agent": "truth-files-data-import"}) as r:
        r.raise_for_status()
        expected = int(r.headers.get("Content-Length") or 0)
        got = 0
        with open(tmp, "wb") as f:
            for chunk in r.iter_content(1 << 20):
                f.write(chunk)
                got += len(chunk)
    if expected and got != expected:
        tmp.unlink(missing_ok=True)
        raise IOError(f"下載不完整：{got} / {expected} bytes")
    tmp.replace(dest)


# ---------------------------------------------------------------- 資料庫

INSERT_SQL = """
INSERT INTO open_traffic_accidents
  (batch_id, accident_class, source_row_no, source_record_id, record_hash, occurred_at,
   county, district, location_text, latitude, longitude, death_count, injury_count,
   weather, light, road_type, accident_type, primary_cause)
VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
ON DUPLICATE KEY UPDATE record_hash = record_hash
"""


def load_env(path: Path) -> Dict[str, str]:
    env: Dict[str, str] = {}
    if path.exists():
        for line in path.read_text(encoding="utf-8-sig").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip()
    for k in ("DB_HOST", "DB_PORT", "MYSQL_DATABASE", "MYSQL_USER", "MYSQL_PASSWORD", "IMPORT_BATCH_SIZE"):
        if os.environ.get(k):
            env[k] = os.environ[k]
    return env


def connect(env: Dict[str, str]):
    import pymysql

    return pymysql.connect(
        host=env.get("DB_HOST", "localhost"), port=int(env.get("DB_PORT", "3307")),
        user=env.get("MYSQL_USER", "truth_user"), password=env.get("MYSQL_PASSWORD", ""),
        database=env.get("MYSQL_DATABASE", "truth_files"), charset="utf8mb4", autocommit=False,
    )


def open_batch(conn, ds: dict, lic: dict, member: str, sha: str) -> Tuple[Optional[int], str]:
    """建立批次；同一檔案已成功匯入則略過，未完成的批次沿用並續傳（靠 record_hash 去重）。"""
    with conn.cursor() as cur:
        cur.execute("SELECT batch_id, status FROM data_import_batches WHERE file_sha256 = %s", (sha,))
        row = cur.fetchone()
        if row and row[1] == "SUCCESS":
            return None, "SKIPPED"
        if row:
            cur.execute("UPDATE data_import_batches SET status='RUNNING', started_at=NOW(), finished_at=NULL "
                        "WHERE batch_id=%s", (row[0],))
            conn.commit()
            return row[0], "RESUMED"
        cur.execute(
            "INSERT INTO data_import_batches (dataset_name, source_agency, source_url, license_name, license_url,"
            " source_file, file_sha256, status) VALUES (%s, %s, %s, %s, %s, %s, %s, 'RUNNING')",
            (ds["title"], ds["agency"], ds["page_url"], lic["name"], lic["url"], member, sha))
        conn.commit()
        return cur.lastrowid, "NEW"


def insert_accidents(conn, batch_id: int, accidents: List[Accident], stats: FileStats, file_tag: str,
                     batch_size: int) -> None:
    with conn.cursor() as cur:
        for i in range(0, len(accidents), batch_size):
            chunk = accidents[i: i + batch_size]
            params = [(
                batch_id, a.accident_class, a.source_row_no,
                clip(f"{file_tag}#{a.source_row_no}", "source_record_id"), a.hash, a.occurred_at,
                a.county, a.district, a.location_text, a.latitude, a.longitude,
                a.death_count, a.injury_count, a.weather, a.light, a.road_type, a.accident_type, a.primary_cause,
            ) for a in chunk]
            inserted = cur.executemany(INSERT_SQL, params)  # 新增回 1、已存在（重複）回 0
            conn.commit()
            stats.inserted += inserted
            stats.duplicate += len(chunk) - inserted


def finish_batch(conn, batch_id: int, stats: FileStats, status: str, notes: str) -> None:
    with conn.cursor() as cur:
        cur.execute(
            "UPDATE data_import_batches SET rows_read=%s, rows_inserted=%s, rows_duplicate=%s, rows_rejected=%s,"
            " status=%s, finished_at=NOW(), notes=%s WHERE batch_id=%s",
            (stats.rows_read, stats.inserted, stats.duplicate, stats.rows_rejected, status, notes[:1000], batch_id))
    conn.commit()


def batch_notes(stats: FileStats) -> str:
    parts = [f"rows_read 為當事者列數；合併為 {stats.accidents} 件事故（新增 {stats.inserted}、重複 {stats.duplicate}）"]
    if stats.reasons:
        parts.append("拒絕：" + "、".join(f"{k} {v}" for k, v in stats.reasons.items()))
    if stats.notes:
        parts.append("清洗：" + "、".join(f"{k} {v}" for k, v in stats.notes.items()))
    return "；".join(parts)


# ---------------------------------------------------------------- 報告

def write_report(report: dict, out_dir: Path) -> Tuple[Path, Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    stamp = report["finished_at"].replace(":", "").replace("-", "").replace(" ", "_")
    jpath = out_dir / f"import_report_{stamp}.json"
    mpath = out_dir / f"import_report_{stamp}.md"
    jpath.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    t = report["totals"]
    lines = [
        f"# 交通事故公開資料匯入報告（{report['finished_at']}）", "",
        f"- 模式：{'試跑（未寫入資料庫）' if report['dry_run'] else '正式匯入'}",
        f"- 資料集：{', '.join(d['title'] + '（' + d['page_url'] + '）' for d in report['datasets'])}",
        f"- 提供機關：{', '.join(sorted({d['agency'] for d in report['datasets']}))}",
        f"- 授權：{report['license']['name']}（{report['license']['url']}）",
        "- 顯名聲明：", *[f"  - {s}" for s in report["license"]["attribution"]],
        "",
        "## 總計", "",
        "| 項目 | 數量 |", "|---|---:|",
        f"| 讀取的當事者列 | {t['rows_read']:,} |",
        f"| 拒絕的當事者列 | {t['rows_rejected']:,} |",
        f"| 合併後事故件數 | {t['accidents']:,} |",
        f"| 新增寫入 | {t['inserted']:,} |",
        f"| 重複（record_hash 已存在） | {t['duplicate']:,} |",
    ]
    if report.get("db_total") is not None:
        lines.append(f"| 資料表目前總筆數 | {report['db_total']:,} |")
    lines += ["", "## 各檔案", "",
              "| 檔案 | SHA-256（前 12 碼） | 狀態 | 當事者列 | 拒絕 | 事故 | 新增 | 重複 |",
              "|---|---|---|---:|---:|---:|---:|---:|"]
    for f in report["files"]:
        lines.append(f"| {f['name']} | {f['sha256'][:12]} | {f['status']} | {f['rows_read']:,} | {f['rows_rejected']:,} | "
                     f"{f['accidents']:,} | {f['inserted']:,} | {f['duplicate']:,} |")
    if t["reasons"]:
        lines += ["", "## 拒絕原因", ""] + [f"- {k}：{v:,}" for k, v in t["reasons"].items()]
    if t["notes"]:
        lines += ["", "## 清洗紀錄（事故仍保留）", ""] + [f"- {k}：{v:,}" for k, v in t["notes"].items()]
    lines += ["", "## 說明", "",
              "- 原始資料每列是一位當事者；同一事故的多位當事者合併為一筆事故，因此事故件數少於讀取列數，這不是資料遺失。",
              "- record_hash = SHA-256(類別、發生日期時間、處理警局、發生地點、原始經緯度、死傷人數、同鍵序號)，資料表有唯一鍵，重複匯入同一份資料不會增加筆數。",
              "- 所有資料皆來自上列官方檔案，未產生或複製任何資料。"]
    if report["target"]:
        ok = (report.get("db_total") or 0) >= report["target"]
        lines.append(f"- 目標 {report['target']:,} 筆：{'已達成' if ok else '未達成，請見總計（如實回報，未以重複或假資料補足）'}。")
    mpath.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return jpath, mpath


# ---------------------------------------------------------------- 主程式

def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="匯入警政署 A1／A2 交通事故公開資料")
    ap.add_argument("--download", action="store_true", help="檔案不存在時從官方網址下載")
    ap.add_argument("--dry-run", action="store_true", help="只清洗與統計，不寫入資料庫")
    ap.add_argument("--target", type=int, default=200000, help="目標筆數（只用於報告）")
    ap.add_argument("--verify-dedup", action="store_true",
                    help="驗證去重：在 Transaction 內重新寫入已匯入的檔案後 ROLLBACK，應全部判定為重複、新增 0 筆")
    args = ap.parse_args(argv)
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    sources = json.loads((HERE / "sources.json").read_text(encoding="utf-8"))
    lic = sources["license"]
    env = load_env(ROOT / ".env")
    batch_size = int(env.get("IMPORT_BATCH_SIZE", "5000") or 5000)
    conn = None if args.dry_run else connect(env)
    if args.verify_dedup:
        try:
            return verify_dedup(conn, sources, batch_size)
        finally:
            conn.close()
    started = time.time()
    files_report, totals = [], {"rows_read": 0, "rows_rejected": 0, "accidents": 0, "inserted": 0,
                                "duplicate": 0, "reasons": Counter(), "notes": Counter()}
    try:
        for ds in sources["datasets"]:
            path = HERE / ds["file"]
            if not path.exists():
                if not args.download:
                    print(f"找不到 {path}，請加上 --download 下載")
                    return 2
                print(f"下載 {ds['title']} …")
                download(ds["download_url"], path)
            print(f"{path.name}  SHA-256 {sha256_file(path)}")
            with zipfile.ZipFile(path) as z:
                for name, info in csv_members(z):
                    stats = FileStats(name=name, sha256=sha256_member(z, info))
                    status = "DRY_RUN"
                    batch_id = None
                    if conn is not None:
                        batch_id, mode = open_batch(conn, ds, lic, name, stats.sha256)
                        if batch_id is None:
                            print(f"  {name}: 已匯入過（同一 SHA-256），略過")
                            files_report.append({**vars_of(stats), "status": "SKIPPED（已匯入）"})
                            continue
                    t0 = time.time()
                    try:
                        accidents = accidents_from_rows(read_rows(z, info), stats)
                        if conn is not None:
                            tag = name.replace("交通事故資料", "").replace(".csv", "")
                            insert_accidents(conn, batch_id, accidents, stats, tag, batch_size)
                            finish_batch(conn, batch_id, stats, "SUCCESS", batch_notes(stats))
                            status = "SUCCESS"
                    except Exception as e:
                        if conn is not None and batch_id is not None:
                            conn.rollback()
                            finish_batch(conn, batch_id, stats, "FAILED", f"失敗：{type(e).__name__}: {e}")
                        raise
                    print(f"  {name}: 當事者列 {stats.rows_read:,}、拒絕 {stats.rows_rejected:,}、事故 {stats.accidents:,}、"
                          f"新增 {stats.inserted:,}、重複 {stats.duplicate:,}（{time.time() - t0:.1f}s）")
                    files_report.append({**vars_of(stats), "status": status})
                    for k in ("rows_read", "rows_rejected", "accidents", "inserted", "duplicate"):
                        totals[k] += getattr(stats, k)
                    totals["reasons"].update(stats.reasons)
                    totals["notes"].update(stats.notes)

        db_total = None
        if conn is not None:
            with conn.cursor() as cur:
                cur.execute("SELECT COUNT(*) FROM open_traffic_accidents")
                db_total = cur.fetchone()[0]
        report = {
            "finished_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "elapsed_seconds": round(time.time() - started, 1),
            "dry_run": args.dry_run, "target": args.target,
            "datasets": [{k: d[k] for k in ("title", "agency", "page_url", "download_url", "dataset_id")}
                         for d in sources["datasets"]],
            "license": lic, "files": files_report, "db_total": db_total,
            "totals": {**{k: v for k, v in totals.items() if k not in ("reasons", "notes")},
                       "reasons": dict(totals["reasons"]), "notes": dict(totals["notes"])},
        }
        jpath, mpath = write_report(report, HERE / "reports")
        print(f"\n讀取 {totals['rows_read']:,} 列 → 事故 {totals['accidents']:,} 件；新增 {totals['inserted']:,}、"
              f"重複 {totals['duplicate']:,}、拒絕列 {totals['rows_rejected']:,}")
        if db_total is not None:
            print(f"資料表總筆數：{db_total:,}（目標 {args.target:,}：{'達成' if db_total >= args.target else '未達成'}）")
        print(f"報告：{mpath.relative_to(ROOT)}、{jpath.relative_to(ROOT)}")
        return 0
    finally:
        if conn is not None:
            conn.close()


def verify_dedup(conn, sources: dict, batch_size: int) -> int:
    """重新處理每個已成功匯入的檔案，在同一個 Transaction 內嘗試寫入後 ROLLBACK（不改變任何資料）。"""
    total_acc = total_new = 0
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*) FROM open_traffic_accidents")
        before = cur.fetchone()[0]
    for ds in sources["datasets"]:
        with zipfile.ZipFile(HERE / ds["file"]) as z:
            for name, info in csv_members(z):
                sha = sha256_member(z, info)
                with conn.cursor() as cur:
                    cur.execute("SELECT batch_id FROM data_import_batches WHERE file_sha256=%s AND status='SUCCESS'", (sha,))
                    row = cur.fetchone()
                if not row:
                    print(f"  {name}: 尚未匯入，略過")
                    continue
                stats = FileStats(name=name, sha256=sha)
                accidents = accidents_from_rows(read_rows(z, info), stats)
                with conn.cursor() as cur:
                    for i in range(0, len(accidents), batch_size):
                        chunk = accidents[i: i + batch_size]
                        stats.inserted += cur.executemany(INSERT_SQL, [(
                            row[0], a.accident_class, a.source_row_no, None, a.hash, a.occurred_at, a.county,
                            a.district, a.location_text, a.latitude, a.longitude, a.death_count, a.injury_count,
                            a.weather, a.light, a.road_type, a.accident_type, a.primary_cause) for a in chunk])
                conn.rollback()
                print(f"  {name}: 重新嘗試寫入 {stats.accidents:,} 件 → 新增 {stats.inserted:,}（已 ROLLBACK）")
                total_acc += stats.accidents
                total_new += stats.inserted
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*) FROM open_traffic_accidents")
        after = cur.fetchone()[0]
    print(f"去重驗證：重新寫入 {total_acc:,} 件，判定為新資料 {total_new:,} 件；資料表筆數 {before:,} → {after:,}")
    return 0 if total_new == 0 and before == after else 1


def vars_of(stats: FileStats) -> dict:
    return {"name": stats.name, "sha256": stats.sha256, "rows_read": stats.rows_read,
            "rows_rejected": stats.rows_rejected, "accidents": stats.accidents, "inserted": stats.inserted,
            "duplicate": stats.duplicate, "reasons": dict(stats.reasons), "notes": dict(stats.notes)}


if __name__ == "__main__":
    sys.exit(main())
