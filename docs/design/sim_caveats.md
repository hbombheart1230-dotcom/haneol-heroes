# 시뮬 주의점 (sim caveats)

시뮬 표를 읽거나 다시 돌릴 때 알아야 할 것. 새 항목은 아래에 덧붙인다.

## 1. 순신 칼 갈래 덤이 판에 한 번만 나던 것 (12-22에 찾음, 가지 claude/frame-gate-1222에서 고침)

- 무엇: 해룡참의 '한 마무리에 한 번' 문 (검기 폭풍 `storm_blades`, 이어 베기 `counter_follow`)이 `Engine.get_physics_frames()` 차이(45프레임)로 열렸다.
  판을 손으로 굴리는 시뮬은 판 하나를 엔진 프레임 하나 안에서 돌리므로 문이 **판에 한 번만** 열렸다. 칼 갈래 패(검기 폭풍·이어 베기)를 고른 순신만 해당.
- 고침: `FinisherOnce` (scripts/heroes/yi_sun_sin/finisher_once.gd).
  게임(결정 시계 없음)은 예전 규칙 그대로 물리 프레임 45 — 게임 동작은 바뀌지 않는다 (일시 정지·히트스톱·느린 기계 포함).
  결정 시계 `EnemyAttack.clock`이 있는 시뮬·시험만 그 시계로 0.75초 (= 60틱의 45).
  `FightClock.beat_now`는 쓰지 않았다: 멈춤이 걸리는 프레임의 delta를 새 배율로 나눠 한 번에 최대 0.25초 뛴다 (Codex 12-22, 아래 build 23 목록).
- 어느 판이 틀렸나 (driver 기준):

| driver | 영향 | 근거 |
|---|---|---|
| BossSim (tests/boss_sim.gd) | **있음**: 칼 갈래 덤이 판에 1번 | `run()`이 await 없이 `_t += DT`로 돈다 (setup에서만 physics_frame 1번) |
| StageSim (tests/stage_sim.gd) | **있음** | BossSim을 잇고, `run_waves()`도 await 없이 돈다 |
| 화력 손 틀 (tests/hero_dps_rig.gd) | 있었음 (12-22 임시 frame_gates로 막았고, 이번에 뺐음) | 같은 손 틱 |
| game_autopilot (tools/sim/game_autopilot.gd + *_ap.gd) | **없음** | 진짜 엔진이 물리 틱마다 돈다 (판 시계 = 물리 틱/60) |

- 다시 돌릴 표: 칼 갈래 패를 고를 수 있는 순신이 들어간 BossSim·StageSim 표는 순신 피해를 적게 셌다.
  - 우두머리 표 (test_boss_balance_sim, test_boss_rush_table_sim, 대장 바로 표): **다시**
  - 물결 판 (test_stage_sim, test_normal_late_sim, test_hero_difficulty_sim): **다시**
  - 2×2 손 봇 판 (SimHuman, BossSim 위): **다시**
  - 패 고르기 조종사 (run_growth / GrownHeroes, StageSim 위): **다시**
  - 광폭 박자 (test_boss_tempo_ratio, BossSim 위): **다시**
  - game_autopilot(`[vs-game]`, 대장 바로 RushAp) 표: 그대로

- build 23 목록 (고치지 않음, 기록만):
  - 예전부터 있던 작은 문제: 프레임 문이라 노도 메아리를 기다리는 0.3초 사이에 일시 정지하면, 게임에서 덤이 두 번 나갈 수 있다.
  - `FightClock.beat_step`은 멈춤이 걸리는 프레임에 한 번 0.25초까지 뛴다 (보통 +0.23초).
    쓰는 곳은 `SceneBeat`(패·처음 안내를 미루는 박자)뿐이다. 판정·쿨타임·피해에는 닿지 않고, 패가 최대 약 0.23초 일찍 뜬다.

## 2. 허수아비 화력 기준 (12-22, 가지 claude/hero-dps-1222)

다 자란 영웅이 단일 대상에 넣는 초당 피해. 실제 판과 5% 안으로 맞춰 확인함.

| 순신 | 광개토 | 사임당 | 세종 |
|---|---|---|---|
| 312 | 226 | 178 | 135 |

## 3. 쉬운 우두머리는 화력·체력 문제가 아님

자기 전장 우두머리를 쓰러뜨리는 데 세종 58~69초, 사임당 33~40초가 걸린다. 그런데 사용자는 둘 다 너무 쉽다고 한다.
그러니 손댈 곳은 위협이다 (필살 답, 이어 치기, 물결). 화력이나 체력을 바꿀 문제가 아니다.

## 4. 메모: 광개토 대 오시와케

광개토로 오시와케를 잡는 데 63초가 걸린다. 그의 다른 두 우두머리는 25초 안팎이다. 기록만 하고 값은 바꾸지 않는다.
