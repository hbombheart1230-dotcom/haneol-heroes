# 평가 칸 넣는 법 (관리 표 = 평가 정본)

판단은 `compare.html`(영웅 평가표)에서 내린다. 결과를 노트 문서 대신 여기에 **칸 하나 = JSON 파일 하나**로 넣는다.
- 파일마다 따로라서 세션끼리 부딪치지 않는다.
- 같은 칸을 새 판으로 다시 재면 **새 파일**을 만든다 (예: `feel-19.json`). 옛 파일은 둔다.

## 1. 파일 하나 만들기 — `tools/stats_table/evidence/<id>.json`

```json
{
 "id": "feel-19",
 "section": "손맛",
 "grade": "bot",
 "build": "test/19 <sha8>",
 "date": "2026-12-08",
 "by": "손맛 연구 세션",
 "title": "한 줄 제목",
 "summary": "결론 한 줄 (선택)",
 "table": {"cols": ["영웅", "칸1", "칸2"], "rows": [["yi_sun_sin", "1", "2"]]},
 "items": [{"text": "목록 한 줄", "status": "처리됨|진행 중|남음", "grade": "user"}],
 "notes": "조건·주의 (선택)",
 "source": "근거 파일·가지 (선택)"
}
```

- 꼭 있어야 하는 칸: `id`, `section`, `grade`, `date`, `title`. `id`는 파일 이름과 같아야 한다.
- `section`: `체감` · `북극성` · `난이도` · `축` · `어긋난 칸` · `손맛` · `피해 몫` · `맞대기` · `고칠 것`. 다른 이름은 1절 끝에 붙는다.
- `grade` (근거 등급, 위가 셈):
  - `user`: 사용자 체감 (사용자 말 원문)
  - `human`: 사람 데이터 (hit_log·녹화·설정 스위치 고른 결과)
  - `bot`: 사람 봇 시뮬
  - `model`: 표 추정
- `table`의 첫 칸에 영웅 id를 쓰면 이름으로 보인다.
- `items`의 `status`·`grade`는 선택이다.
- 손맛 실측은 `"version": "v19"`(stats.json 판 키)와 `"feel": {영웅 id: {hits_s, kills_min, stop_pct, …}}`을 넣으면 축 아래 손맛 표가 그 판에서 읽는다. 칸 이름은 `feel.js` FEEL_COLS를 따른다.

## 2. 만들어 주는 도구

- 손맛·피해 몫: `probe/skill_share_ap.gd`.
  - 명령은 파일 머리에 있다.
  - `[feel]`·`[share]` 줄을 평균해서 위 모양으로 넣는다.
- 북극성 (구간별 머문 시간·맞은 피해·진 자리), 자동 조작 기록 폴더에서:
  `python -I tools/stats_table/evidence/northstar_from_logs.py <로그 폴더> "test/19 <sha8>" 2026-12-08 > tools/stats_table/evidence/northstar-19.json`
- 난이도 36칸:
  - `ap_tools/bands_table.py <out>`의 표를 `bands-<판>.json` `table`에 넣는다.
  - 물결별·광폭 구간 표는 `segments`(같은 table 모양)로 덧붙인다.
  - `bands-<판>.json` 칸 이름 (메인 12-08 승인): `영웅, 전장, 보통, 어려움, 지옥, 보통 우두머리+광폭 진 몫, 어려움 우두머리+광폭 진 몫, 지옥 우두머리+광폭 진 몫`.
    - 띠 칸: `miss50 (90%) ✓` 또는 `+n`/`−n` — 판정 규칙 (사용자 12-08): 난이도 범위 보통 18~25 · 어려움 10~16 · 지옥 5~8 (세종 전장 보통 −3), 1~2 밖은 둠, 3 이상 고침.
    - 같은 영웅 장 순서 1장 ≥ 2장 ≥ 3장 (2장이 1장보다 2 넘게 쉬우면 밖, 3장은 1장보다 3 이상 낮게) — 어긋남은 `items`에 `"<영웅> <난이도> 장 순서: …"`.
    - 진 몫 칸: 진 판 가운데 우두머리·광폭 구간에서 죽은 몫, 예: `43% (20/46)`, 없으면 `—`. 높을수록 북극성 "잡몹은 쓸고 우두머리는 빡세게"에 가까움 — miss50과 같이 판단에 쓴다.

## 3. 모으고 보기

```
python -I tools/stats_table/bundle_evidence.py build/stats_table
```

- 결과: `build/stats_table/evidence.json`.
- `make.sh`도 끝에 이걸 부른다.
- 고장 난 칸은 이름을 알리고 건너뛴다 (종료 코드 1).
- 넣은 파일은 가지 `tools/stats-table`에 커밋한다. 다른 가지에서 만들었으면 파일 경로를 수치표 세션에 보내면 옮긴다.
