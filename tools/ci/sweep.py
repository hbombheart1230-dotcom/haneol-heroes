"""파일 묶음 훑기 (review.py --paths): 차이가 아니라 지금 코드 전체를 본다. 지적만 하고 고치지 않는다.
묶음 = 파일·폴더 목록. 부르는 쪽은 class_name과 파일 이름을 저장소에서 찾아 줄 몇 개만 붙인다.
"""
import re
import subprocess
from pathlib import Path

MAX_USER_CHARS = 300_000
CALLERS_PER_NAME = 8
TASK = """## 이번 일: 출시 전 코드 훑기 (차이 검토가 아니다)
아래 파일들은 지금 코드 전체다. 진짜 버그만 찾는다: null·해제된 객체 접근, 신호 두 번 연결, 저장·불러오기가 깨지거나 사라지는 길,
결제·복원이 잘못 열리거나 영영 안 열리는 길, 앱이 뒤로 가거나 죽었다 다시 켤 때, 멈춤·느린 시간 때의 타이머,
출시(릴리스) 빌드에서만 다른 길(OS.is_debug_build), 아무것도 확인하지 않는 시험.
이름·정리·취향·400줄 같은 규칙 지적은 쓰지 않는다. 코드에서 실제로 그 일이 나는 순서를 problem에 적을 수 없으면 쓰지 않는다.
부르는 쪽까지 따라가 실제로 닿는 길이 확인된 것만 major 이상으로 쓴다 ("이런 상태라면"만으로는 minor 이하).
severity: blocker·major = 돈·진행·충돌이 걸린 것, minor = 드문 경우. nit는 쓰지 않는다. 확인이 더 필요하면 "확인 필요"."""


FLOWS = {"purchase": """## 이번 일: 결제·저장 흐름 따라가기 (파일별 흠 찾기가 아니다)
아래 파일은 지금 코드 전체다. 다음 흐름을 하나씩 처음부터 끝까지 코드로 따라가 돈·진행·기록이 사라지거나 잘못 열리는 자리를 찾는다.
1. 사는 중(결제창이 떠 있거나 결과가 오기 전)에 앱이 꺼졌다 다시 켬  2. 보류 결제(PENDING)가 나중에 승인·취소됨
3. 환불 뒤 다시 잠김 (조회에 없음)  4. 앱을 지우고 다시 깔아 복원  5. 저장하는 중 앱이 꺼짐 · 저장 파일이 깨짐
6. 옛 판이 저장한 파일을 새 판이 읽음 (이전).
흐름마다 summary에 "흐름 번호: 괜찮음 / 문제" 한 줄씩 적는다. findings는 실제로 닿는 길이 확인된 것만, problem에 일이 나는 순서를 적는다.
severity: blocker·major = 돈·기록이 걸린 것, minor = 드문 경우. nit 금지. 확인이 더 필요하면 "확인 필요"."""}


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True).stdout.decode("utf-8", "replace")


def expand(repo, sha, paths):
    tree = git(repo, "ls-tree", "-r", "--name-only", sha).splitlines()
    out = []
    for p in paths:
        p = p.strip().rstrip("/")
        hit = [f for f in tree if f == p or (f.startswith(p + "/") and f.endswith((".gd", ".tres", ".tscn", ".godot")))]
        if not hit:
            raise SystemExit(f"묶음에 없는 경로: {p}")
        out += [f for f in hit if f not in out]
    return out


def callers(repo, sha, files, texts):
    names = []
    for f in files:
        m = re.search(r"^class_name\s+(\w+)", texts[f], re.M)
        names.append(m.group(1) if m else Path(f).name)
    out = []
    for n in names:
        raw = git(repo, "grep", "-n", "-w", "-F", n, sha, "--", "*.gd", "*.tscn", "project.godot")
        rows = [r[len(sha) + 1:] for r in raw.splitlines()]
        rows = [r for r in rows if r.split(":", 1)[0] not in files]
        if rows:
            out.append(f"### {n} ({len(rows)}곳)\n" + "\n".join(r[:200] for r in rows[:CALLERS_PER_NAME]))
    return "\n".join(out)


def build(repo, sha, ref_name, paths, flow=""):
    """(user 글, 잘린 것, 본 파일)"""
    files = expand(repo, sha, paths)
    texts = {f: git(repo, "show", f"{sha}:{f}") for f in files}
    task = FLOWS.get(flow, TASK)
    parts = [f"검토 대상: {ref_name} @ {sha}", "", task, ""]
    used, cut, seen = len(task), [], []
    for f in files:
        body = "\n".join(f"{i + 1:4d}| {l}" for i, l in enumerate(texts[f].splitlines()))
        if used + len(body) > MAX_USER_CHARS:
            cut.append(f"{f} ({len(body)}자)")
            continue
        parts.append(f"<file path=\"{f}\">\n{body}\n</file>")
        used += len(body)
        seen.append(f)
    parts.append("\n## 부르는 쪽 (묶음 밖, 이름마다 몇 줄)\n" + callers(repo, sha, seen, texts)[:40_000])
    if cut:
        parts.insert(3, "## 잘림 — 보내지 않은 파일\n" + "\n".join(f"- {c}" for c in cut))
    return "\n".join(parts), cut, seen
