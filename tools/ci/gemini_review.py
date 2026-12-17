"""영상(mp4)을 Gemini가 통째로 보고 평가한다 (Codex·Claude 옆 세 번째 검토자, 12-17 메인). capture.yml check_gemini가 부른다.
python tools/ci/gemini_review.py <mp4 ...> --out <폴더> --spent-month <Gemini 달 누계 USD> [--note 설명] [--model gemini-pro-latest|gemini-flash-latest] [--dry-run]

이해·검토 전용 — 게임 그림을 만드는 데 쓰지 않는다 (게임 그림은 Codex image_gen만).
Files API로 올리고(처리 끝날 때까지 기다림) generateContent에 다섯 물음 + note의 첫 판 물음, 한국어 답, 끝나면 파일을 지운다.
돈 지키기: 영상 하나 상한 --max-clip-usd (0.20, 최악 비용으로 미리 막음), run 상한 --max-run-usd (0.6), 달 상한 --max-month-usd (10).
비용은 응답 usageMetadata로 계산 (생각 토큰은 출력값). 키는 환경 변수 GEMINI_API_KEY로만, 머리글(x-goog-api-key)로만 보낸다 — 주소·기록에 적지 않는다.
출력: <out>/image_check.md (job 요약), <out>/gemini_review.json, <out>/cost.txt. 종료 코드는 늘 0.
"""
import argparse
import io
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

API = "https://generativelanguage.googleapis.com"
PRICE = {  # USD / 1M 토큰. 2.5는 새 키에 막힘 (12-17 404) → -latest 별칭. 값은 일부러 높게 잡은 어림 (장부가 적게 세지 않게)
    "gemini-pro-latest": (4.0, 18.0),
    "gemini-flash-latest": (0.6, 4.0),
}
MAX_OUT = 6000
VIDEO_TOK_PER_SEC = 300  # 기본 해상도 영상 ~263/초 + 소리 32/초, 넉넉히
MAX_CLIPS = 4

QUESTIONS = [
    ("intuitive", "처음 보는 사람이 한눈에 무엇을 해야 하는지 알까"),
    ("covered", "효과·화면 글·다른 적에 일부 가려져도 추측이 되나"),
    ("depth", "입체감 (그림자, 앞뒤 겹침, 땅에 닿음)"),
    ("natural", "이 세계(수묵 붓 그림 전장)에 자연스러운가"),
    ("other_games", "다른 게임은 비슷한 순간을 어떻게 하나 (2~3개 이름과 빌릴 점)"),
]

SCHEMA = {
    "type": "OBJECT", "required": ["summary", "first_timer", "points", "top_fixes"],
    "properties": {
        "summary": {"type": "STRING"},
        "first_timer": {"type": "STRING"},
        "points": {"type": "ARRAY", "items": {"type": "OBJECT", "required": ["item", "score", "why", "fix"], "properties": {
            "item": {"type": "STRING", "enum": [k for k, _ in QUESTIONS]},
            "score": {"type": "INTEGER"}, "why": {"type": "STRING"}, "fix": {"type": "STRING"}}}},
        "top_fixes": {"type": "ARRAY", "items": {"type": "STRING"}},
    },
}


def key() -> str:
    return os.environ.get("GEMINI_API_KEY", "").strip()


def req(method: str, url: str, body: bytes = b"", headers=None, want_headers=False):
    h = {"x-goog-api-key": key(), **(headers or {})}
    r = urllib.request.urlopen(urllib.request.Request(url, data=body if method != "GET" else None, method=method, headers=h), timeout=330)
    data = r.read()
    return (r.headers, data) if want_headers else data


def duration(path: Path) -> float:
    try:
        out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                             capture_output=True, text=True, timeout=30).stdout.strip()
        return float(out)
    except Exception:
        return 60.0  # 모르면 넉넉히 (최악 비용으로 막게)


def upload(path: Path) -> dict:
    size = path.stat().st_size
    hdr, _ = req("POST", f"{API}/upload/v1beta/files", json.dumps({"file": {"display_name": path.name}}).encode(), {
        "X-Goog-Upload-Protocol": "resumable", "X-Goog-Upload-Command": "start",
        "X-Goog-Upload-Header-Content-Length": str(size), "X-Goog-Upload-Header-Content-Type": "video/mp4",
        "Content-Type": "application/json"}, want_headers=True)
    url = hdr.get("x-goog-upload-url") or hdr.get("X-Goog-Upload-URL")
    f = json.loads(req("POST", url, path.read_bytes(), {
        "Content-Length": str(size), "X-Goog-Upload-Offset": "0", "X-Goog-Upload-Command": "upload, finalize"}))["file"]
    for _ in range(60):  # 처리 (PROCESSING → ACTIVE)
        if f.get("state") == "ACTIVE":
            return f
        if f.get("state") == "FAILED":
            raise RuntimeError("파일 처리 실패")
        time.sleep(3)
        f = json.loads(req("GET", f"{API}/v1beta/{f['name']}"))
    raise RuntimeError("파일 처리 시간 넘음")


def prompt(name: str, note: str) -> str:
    return "\n".join([
        "너는 붓 그림(수묵) 세로 화면 모바일 액션 게임의 장면을 처음 보는 사람의 눈으로 평가하는 검토자다. 답은 모두 쉬운 한국어로.",
        f"이 영상은 '{name}'이다. 움직임·때(언제 무엇이 뜨고 사라지는지)를 함께 보라.",
        "다섯 항목을 1~5점, 까닭 한 줄, 구체적인 고침 한 줄씩으로 평가하라:",
        *[f"- {k}: {v}" for k, v in QUESTIONS],
        "색 규칙: 빨강은 적 공격 예고에만, 금색은 기세를 꺾는 순간에만, 보라 없음. 어기면 고침에 적어라.",
        "first_timer에는 만든 쪽 물음에 대한 답을 두 줄 이하로. top_fixes는 가장 중요한 고침 셋.",
        f"만든 쪽 설명과 물음: {note}" if note else "",
    ])


def ask(model: str, f: dict, name: str, note: str) -> dict:
    tried_429 = False
    for i in range(4):  # 503 몰림·500: 잠깐 쉬고 다시. 429(무료 한도): 한 번만 60초 쉬고 다시, 또 걸리면 보고 (메인 12-17 "돌리지 마라")
        try:
            return _ask(model, f, name, note)
        except urllib.error.HTTPError as e:
            if e.code == 429 and not tried_429:
                tried_429 = True
                time.sleep(60)
                continue
            if e.code not in (500, 503) or i == 3:
                raise
            time.sleep(15 * (i + 1))
    raise RuntimeError("unreachable")


def _ask(model: str, f: dict, name: str, note: str) -> dict:
    body = {"contents": [{"role": "user", "parts": [
        {"file_data": {"mime_type": "video/mp4", "file_uri": f["uri"]}}, {"text": prompt(name, note)}]}],
        "generationConfig": {"maxOutputTokens": MAX_OUT, "responseMimeType": "application/json", "responseSchema": SCHEMA}}
    return json.loads(req("POST", f"{API}/v1beta/models/{model}:generateContent", json.dumps(body).encode(), {"Content-Type": "application/json"}))


def cost(model: str, usage: dict) -> float:
    pin, pout = PRICE[model]
    tin = usage.get("promptTokenCount", 0)
    tout = usage.get("candidatesTokenCount", 0) + usage.get("thoughtsTokenCount", 0)
    return tin * pin / 1e6 + tout * pout / 1e6


def main() -> int:
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--out", required=True)
    ap.add_argument("--spent-month", type=float, default=0.0)
    ap.add_argument("--model", default="gemini-flash-latest", choices=list(PRICE))
    ap.add_argument("--max-clip-usd", type=float, default=0.20)
    ap.add_argument("--max-run-usd", type=float, default=0.6)
    ap.add_argument("--max-month-usd", type=float, default=10.0)
    ap.add_argument("--note", default="")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    files = [Path(p) for p in a.paths if p.lower().endswith(".mp4") and Path(p).exists()]
    pin, pout = PRICE[a.model]
    results, spent, skipped = [], 0.0, []
    for i, p in enumerate(files):
        if i > 0 and not a.dry_run:
            time.sleep(40)  # 무료 등급 분당 한도 (영상 토큰이 커서 몰아 보내면 429, 12-17)
        if i >= MAX_CLIPS:
            skipped.append((p.name, f"한 번에 {MAX_CLIPS}개까지"))
            continue
        worst = (duration(p) * VIDEO_TOK_PER_SEC + 2000) * pin / 1e6 + MAX_OUT * pout / 1e6
        if worst > a.max_clip_usd:
            skipped.append((p.name, f"영상 하나 상한 ${a.max_clip_usd} (최악 ${worst:.3f}) — 짧게 자르거나 flash"))
            continue
        if spent + worst > a.max_run_usd or a.spent_month + spent + worst > a.max_month_usd:
            skipped.append((p.name, f"run ${a.max_run_usd} / 달 ${a.max_month_usd} 상한 (누계 ${a.spent_month:.2f})"))
            continue
        if a.dry_run:
            results.append({"clip": p.name, "worst_usd": round(worst, 4), "dry_run": True})
            continue
        f = None
        try:
            f = upload(p)
            r = ask(a.model, f, p.name, a.note)
            spent += cost(a.model, r.get("usageMetadata", {}))
            text = r["candidates"][0]["content"]["parts"][0]["text"]
            results.append({"clip": p.name, **json.loads(text)})
            print(f"[gemini] {p.name} 끝", flush=True)
        except Exception as e:
            code = getattr(e, "code", None)
            if code is None:  # HTTP 오류 응답은 값을 받지 않음; 끊김(코드 없음)만 최악으로
                spent += worst if f else 0.0  # 올린 뒤 끊김: 적게 세지 않게 최악으로
            body = ""
            try:
                body = e.read().decode("utf-8", "replace")[:300] if hasattr(e, "read") else str(e)[:300]
            except Exception:
                pass
            results.append({"clip": p.name, "error": type(e).__name__, "status": code, "body": body, "step": "ask" if f else "upload"})
            print(f"[gemini] {p.name} 실패 {code}", flush=True)
            if code == 404 and f:  # 모델 이름이 없음: 쓸 수 있는 모델을 적어 둔다
                try:
                    names = [m["name"] for m in json.loads(req("GET", f"{API}/v1beta/models?pageSize=200")).get("models", [])
                             if "generateContent" in m.get("supportedGenerationMethods", [])]
                    results[-1]["models"] = [n for n in names if "gemini" in n][:40]
                except Exception:
                    pass
        finally:
            if f:
                try:
                    req("DELETE", f"{API}/v1beta/{f['name']}")
                except Exception:
                    pass
    (out / "gemini_review.json").write_text(json.dumps(
        {"model": a.model, "usd": round(spent, 5), "results": results, "skipped": skipped}, ensure_ascii=False, indent=1), encoding="utf-8")
    md = [f"### 영상 검토 Gemini ({a.model}) — 무료 등급 (어림 ${spent:.4f}, 장부 $0)"]
    for r in results:
        if "error" in r or r.get("dry_run"):
            md.append(f"- **{r['clip']}** {'— 연습 최악 $' + str(r.get('worst_usd')) if r.get('dry_run') else '⚠ 확인 못 함 ' + str(r.get('error')) + ' ' + str(r.get('status')) + ' ' + str(r.get('step', '')) + ' ' + str(r.get('body', '')).replace(chr(10), ' ')}")
            if r.get("models"):
                md.append("  - 쓸 수 있는 모델: " + ", ".join(r["models"]))
            continue
        md.append(f"- **{r['clip']}** {r.get('summary', '')}")
        md.append(f"  - 처음 하는 사람: {r.get('first_timer', '')}")
        md += [f"  - {x['item']} {x['score']}/5: {x['why']} → {x['fix']}" for x in r.get("points", [])]
        md += [f"  - 고침: {x}" for x in r.get("top_fixes", [])]
    md += [f"- {n}: 건너뜀 ({why})" for n, why in skipped]
    if not files:
        md.append("- 검토할 mp4 없음")
    (out / "image_check.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    billed = len([r for r in results if not r.get("dry_run")]) if spent > 0 else 0
    # 무료 등급 키 (메인 12-17): 돈이 안 나감 → 장부에는 0. 위 어림·상한은 유료로 바뀔 때를 위한 안전망으로 둔다.
    (out / "cost.txt").write_text(f"0.000000 {billed}\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
