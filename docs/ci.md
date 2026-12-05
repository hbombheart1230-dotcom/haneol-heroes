# 클라우드 시험 (GitHub Actions)

무거운 gdUnit 시험(특히 sim)을 GitHub 러너에서 돌린다. 공개 저장소라 무료, 러너 하나에 4 CPU·16GB.
내 PC의 시험 잠금(`build/gdunit.lock`)을 잡지 않으니 PC에서 다른 일을 해도 된다.

- 워크플로: `.github/workflows/gdunit.yml` (손으로 돌릴 때만)
- sim 스위트는 **하나당 러너 하나**에서 동시에 돈다. 비시뮬 스위트는 러너 하나에서 3조각.
- 시험할 코드는 `ref`(가지·SHA). 시험 도구 `tools/test/parallel_gdunit.py`는 워크플로가 있는 가지 것을 쓴다.
- 안 하는 것: APK·AAB 만들기, 서명, Play 올리기, 셰이더 검사(headless는 셰이더를 못 컴파일함 — `shader_gl_check`는 PC에서).

## 돌리기

```powershell
gh workflow run gdunit.yml --ref int/0.4.4 -f ref=int/0.4.4 -f sims=test_stage_sim,test_boss_sim -f seeds6=true
```

```powershell
gh workflow run gdunit.yml --ref int/0.4.4 -f ref=6b99d26c -f only=test_korean_wording,test_fonts -f sims=none
```

입력:

| 입력 | 뜻 |
|---|---|
| `ref` | 시험할 가지나 SHA. 비우면 `--ref`의 가지 |
| `only` | 비시뮬 스위트, 쉼표로. **정확한 이름**. 비우면 비시뮬은 안 돈다. 시험도 scripts도 없으면 실패(`0 tests ran`), 없는 이름을 적어도 실패 |
| `sims` | sim 스위트, 쉼표로. 하나당 러너 하나. **비우면 `tools/test/tiers.json`의 sim 전부**, `none`이면 sim 없음 |
| `scripts` | 덤 스크립트, 쉼표로. `res://tools/....gd`는 `-s`로 돌리고(탐침), `check:res://tools/....gd`는 `--check-only`(구문 확인). tools/ 밖은 거절. 출력 끝 40줄이 요약에 |
| `hh_env` | 시험용 환경 변수, 쉼표로. `HH_`로 시작하는 이름만, 값은 글자·숫자·`._-`만 (예: `HH_CHARGE_AI=1`) |
| `seeds6` | `true`면 씨앗 여섯 (`HH_SLOW=1 HH_SEEDS=6`, 로컬 A8과 같음). 기본은 씨앗 하나 |

`--ref`는 워크플로 파일이 있는 가지 (지금은 `int/0.4.4`; `ci/gdunit-actions`는 합친 뒤 지워졌다). 시험할 다른 가지·SHA는 `-f ref=`로.

## 결과 보기

```powershell
gh run list --workflow gdunit.yml --limit 5
```

```powershell
gh run watch <실행 번호>
```

- 실행 페이지 **Summary**: 스위트마다 통과·실패 수, 걸린 시간, `[stage-sim]`·`[boss-sim]`·`[boss-balance]` 같은 측정 줄(접힌 칸).
- 전체 로그는 artifact (`gdunit-<스위트>`, 14일 보관): `pg_run.txt`(요약), `sim_lines.txt`, `tag_lines.txt`(모든 `[태그]` 줄), `shard_*/log.txt`.

```powershell
gh run download <실행 번호> -D build/ci_runs/<실행 번호>
```

비교: `sim_lines.txt`는 정렬돼 있어 같은 SHA·같은 씨앗이면 그대로 `diff` 하면 된다.
**단, 클라우드끼리만.** 클라우드(리눅스)는 두 번 돌려도 줄이 똑같지만, 내 PC(윈도우) 줄과는 앞 물결만 같고
뒤로 갈수록 달라진다 (수학 함수 끝자리 차이가 긴 싸움에서 커짐, 2026-11-30 test_stage_sim @ 6b99d26c로 확인).
그래서 sim 기준 줄은 클라우드에서 한 번 새로 떠 두고 그것과 비교한다. 통과·실패 판정은 양쪽 다 쓸 수 있다.

## 알아 둘 것

- 첫 실행은 Godot 받기와 `--import`에 몇 분 더 걸린다. 다음부터는 캐시(Godot 실행 파일, `.godot/`)를 쓴다.
- 시간 제한: sim 스위트 하나 90분, 비시뮬 묶음 60분, 잡 하나 120분 (가장 긴 boss_balance 씨앗 6이 25~33분).
- 같은 입력(ref·only·sims·seeds6·hh_env·scripts)으로 다시 돌리면 앞 실행은 꺼진다. 입력이 하나라도 다르면 함께 돈다.
- 액션은 커밋 SHA로 고정, Godot ZIP은 공식 SHA512로 확인한다. Godot 버전을 올리면 `GODOT_SHA512`도 고친다.
- 비밀키는 넣지 않는다. 이 워크플로는 저장소 읽기만 한다.
