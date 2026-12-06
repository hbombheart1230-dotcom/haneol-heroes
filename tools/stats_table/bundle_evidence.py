"""평가 칸 모으기: tools/stats_table/evidence/*.json → <out>/evidence.json (compare.html이 읽음).
usage: python -I bundle_evidence.py [out 폴더, 기본 build/stats_table]
칸 모양은 evidence/README.md. 고장 난 칸은 이름을 알리고 건너뛴다 (나머지는 그대로 모음)."""
import glob, json, os, sys

sys.stdout.reconfigure(encoding="utf-8")
HERE = os.path.dirname(os.path.abspath(__file__))
NEED = ("id", "section", "grade", "date", "title")
GRADES = ("user", "human", "bot", "model")


def main(out):
    items, bad = [], []
    for f in sorted(glob.glob(os.path.join(HERE, "evidence", "*.json"))):
        try:
            e = json.load(open(f, encoding="utf-8"))
            miss = [k for k in NEED if not e.get(k)]
            if e.get("id") != os.path.basename(f)[:-5]:
                raise ValueError(f"id {e.get('id')} ≠ 파일 이름")
            if miss or e["grade"] not in GRADES:
                raise ValueError(f"빈 칸 {miss} 또는 grade {e.get('grade')}")
            items.append(e)
        except Exception as ex:  # noqa: BLE001 — 한 칸이 고장 나도 나머지는 모은다
            bad.append(f"{os.path.basename(f)}: {ex}")
    items.sort(key=lambda e: (e["section"], e["date"]), reverse=False)
    os.makedirs(out, exist_ok=True)
    json.dump(items, open(os.path.join(out, "evidence.json"), "w", encoding="utf-8"), ensure_ascii=False)
    print(f"[evidence] {len(items)} 칸 → {out}/evidence.json" + (f", 건너뜀 {len(bad)}: " + "; ".join(bad) if bad else ""))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "build", "stats_table")))
