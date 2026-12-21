# 모용희 눈보라 — 판 점검 결과 (12-21, 클라우드 일꾼)

할 일: `element_murongxi_task.md`. 규칙: `enemy_art_rules.md` 점검표 6~9.

## 찍은 방법 (12-21 다시 찍기, `element_murongxi_reboard.md`)
- 판 도구에 같은 칸 고침(`ShotFixed`)이 들어간 뒤 `element_north_result.md`와 같은 방법으로 다시 찍었다.
  `HH_BOARD_READS=1 HH_BOARD_CLIP=1 HH_BOSS_ELEMENT=0/1 HH_BOARD_ONLY=<기술> godot … --rendering-driver opengl3 --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_fx_board.gd -- <out> yodong_402 res://data/enemies/yodong_murongxi.tres 0` (xvfb)
  → `python3 tools/shots/element_pair_board.py <지금> <새로> 0 <판> --post 1.8 --crop 30,100,510,620 --scale 0.36`. 갈고리는 `--post 2.2`(이어지는 내려 베기 예고까지), 천왕 눈보라는 `HH_BOARD_TAIL=60 --post 3.0`(연타 끝까지).
- **이름 없는 기술 (할 일 2):** 판 도구 `boss_fx_board.gd`가 `HH_BOARD_ONLY`를 move_name뿐 아니라 `resource_name`·sub_resource id(`Resource.get_scene_unique_id()`)로도 고른다. `HH_BOARD_READS=1`은 버릇 기술의 이어치기(`follow_up`)도 목록에 넣는다. 그래서 `HH_BOARD_ONLY=M_hook`(갈고리 당기기), `M_shove`, `M_chop`(내려 베기)이 찍힌다. 고른 기술은 판의 0번(`clip0`)이고 `MAX_MOVES` 밖이어도 된다. 게임 데이터의 이름은 그대로다 (임시 사본도 쓰지 않음).
- **같은 칸:** 친 칸 번호는 모든 기술에서 지금·새로가 같다 (칼 48, 눈보라 고리 60, 방패 54, 갈고리 54, 천왕 72, 내려 베기 57). idle 그리기도 두 모드가 같다 (155.6/166). 예고 첫 칸의 화면 차는 0.8~1.1%다 (거의 원소 예고 기운). 이전 판은 장면이 달랐는데, 이제는 위아래 줄의 대장·목책·영웅 자리가 같다.
- 판 `docs/vfx/boards/murongxi_<기술>.png`: 줄 짝마다 위 = 지금, 아래 = 새로. 33ms 칸, 칸 이름은 친 순간 기준 ms.

| 기술 | 판 |
|---|---|
| 칼 휘두르기 | `murongxi_chop_swing.png` |
| 눈보라 고리 | `murongxi_snow_ring.png` |
| 방패 성벽 | `murongxi_shield_wall.png` |
| 갈고리 당기기 (+ 이어지는 내려 베기 예고) | `murongxi_hook_pull.png` |
| 천왕 눈보라 (큰 박자) | `murongxi_heaven_blizzard.png` |
| **내려 베기** (새, `slam_art` = chop_blizzard) | `murongxi_chop_down.png` (아래 줄은 V_chop 고친 뒤) |

## 점검표 6~9

6 = +0~33ms에 절반 이하, 먹 → 색 → 빛. 7 = 꼬리·얇은 곳부터 마름. 8 = 몸이 그림 사이로 보임, 연타에 진한 터짐이 2장 넘게 겹치지 않음.
9 = `BOSSFX draws_avg/max` 지금 → 새로 (보통, 클립 판, 친 뒤 132틀; 천왕은 192틀). 두 모드 idle은 같다 (155.6/166).
6번은 몸 둘레 칸(460x480)을 원래 크기의 0.6배로 키워 **눈으로** 보았다. 바뀐 화소를 명도 3단으로 세어 보았지만, 대장 몸짓이 차지하는 몫이 커서 쓸 수 없었다.

| 기술 | 새 그림이 나타나는 방식 | 6 | 7 | 8 | 9 지금 → 새로 |
|---|---|---|---|---|---|
| 칼 휘두르기 | spin.png 초승달에 결 `0.86/−0.43` + 눈보라 획(Cone) + 눈 덩이 | O: +0엔 가는 먹 한 줄, +33에 획 앞, +67~100에 몸, 빛 조각은 그 뒤 | O: +300부터 말린 끝·얇은 곳이 끊김 | O: 초승달 안이 비어 영웅이 보임 | 150.4/161 → 151.2/162 |
| 눈보라 고리 | storm_blizzard 바깥 결(`paint_out`, from 0.1) | △: +0은 옅은 물방울과 가운데의 옅은 밝은 심(아래 공용), +67 짙은 먹 획, +100 고리 다 그어짐 | O: +165부터 바깥 꼬리가 끊김 | O: 가운데 빈 눈 | 151.8/157 → 153.8/163 |
| 방패 성벽 | wall_blizzard 둘레 결(시계, from −0.08) | △: +0엔 짙은 머리 한 곳뿐이고 +33~100에 한 바퀴. 다만 +0에 영웅 발밑 밝은 심이 같이 뜸 (공용) | O: +300~600에 위쪽 말린 끝부터 사라짐 | O: 고리 안이 비어 영웅·목책이 보임 | 162.5/169 → 163.8/174 |
| 갈고리 당기기 | hook_blizzard 띠(V_band) + 원소 획(Hook) | O: +0엔 띠 끝 몇 점, +33~133에 띠를 따라 차례로 | O: 띠가 꼬리 쪽부터 끊기고 +467에 거의 다 마름 | O: 띠가 가늘어 영웅이 가려지지 않음 | 149.2/156 → 152.2/163 |
| 천왕 눈보라 | storm_blizzard(V_storm) 고리가 예고마다 + Slam 획 | △: 한 번 칠 때마다 +0은 옅은 밝은 심과 물방울, 먹 획은 +67부터 | O: 앞 고리가 마르며 넘어감 | O: 진한 고리가 한 자리에 2장 넘게 겹치지 않음. 몸이 보임 | 162.1/181 → 163.9/186 |
| **내려 베기** (새) | chop_blizzard 초승달 결 `0.86/−0.43` + 바뀐 storm 고리 + Slam 획 | 고치기 전 **X**: +0~33에 가운데 흰 밝은 심과 빛 번쩍이 먼저 차고, 먹 초승달은 +67에 옴 (빛 → 먹). 고친 뒤 **O**: +0은 옅은 물방울뿐(지금 모드에도 있는 공용 튐), +67~100에 먹 초승달 머리부터, 고리가 그 뒤 | O: +300부터 초승달 끝이 끊기고 +900에 고리 조각만 | O: 영웅이 초승달·고리 사이로 보임, 한 번 치는 기술 | 149.5/156 → 151.8/164 (고친 뒤 151.6/163) |
| 버릇 밀치기 (M_shove) | 이번 판에서 빠짐 — 판 도구로 찍을 수는 있음 (`HH_BOARD_ONLY=M_shove`). 할 일 1의 목록 밖이라 점검하지 않았다 | | | | |

**9번:** 모든 기술이 늘었다: 평균 +0.8~+3.0, 최대 +1~+7. 이유는 앞과 같다. 새로 모드는 원소 획과 눈 덩이를 그림 위에 더하고(`keep_art`), 붓 결은 부채 조각으로 그린다. 이제 장면이 같으므로 늘어난 양은 모두 원소 몫이다. 가장 큰 것은 갈고리(+3.0/+7)와 내려 베기(+2.1/+7)로, 원소 획 2개(echo)와 가루 때문이다. 늘어난 양은 화면 전체(≈150~165)의 2% 안이다.

## 고친 것 (데이터만)
- (다시 찍기) `murongxi_blizzard.tres` V_chop에 `stack = Chop_no_core`(`VfxStackData enabled = false`)를 넣었다. 그러면 공용 틀(`BossFxFrame.staged_for`)이 V_chop에 밝은 심과 잔향 겹을 붙이지 않는다. 내려 베기는 판정 가운데가 영웅 발밑이라, 밝은 심(본 그림 모양을 결 없이 가운데서 번지게 + 큰 더하기 번쩍)이 +0~33에 먼저 차서 6번이 X였다. 잔향(0.4초 뒤 다시 보임)도 같이 빠지지만, 초승달 마름은 본 그림이 맡는다. 그리기는 151.8/164 → 151.6/163이다.
- `data/vfx/element/murongxi_blizzard.tres` V_wall `paint_from 0.0 → -0.08`. wall_blizzard 그림의 굵은 머리는 2시(약 −29°)에서 시작해 시계 방향으로 돈다. 0이면 결이 3시에서 시작해 머리 윗부분이 맨 마지막(f≈0.92)에 칠해진다. 이제 머리 전체가 먼저 칠해진다. 방향(시계)은 맞아서 그대로 두었다.
- 칼 휘두르기(spin 초승달 `-0.43`)와 갈고리 띠(+x = 꼬리 → 끝)는 그림 방향과 맞아 그대로 두었다.

## 적어만 둠 (공용 코드, 고치지 않음)
- (다시 찍기) `boss_fx_frame.gd` `core()`의 밝은 심은 본 그림의 `paint_sweep`·`paint_from`·`paint_out`을 옮기지 않는다. 그래서 BossBrush가 들여도 결 없이 가운데에서 번지고, 빛 번쩍(`core_glow_*`)은 +0에 온다. 사임당 차례(먹 → 색 → 빛)와 거꾸로다. 눈보라 고리·방패 성벽·천왕 눈보라 6번의 △가 이것 때문이다. 공용 쪽에서 심에 결 값을 옮기거나 심을 `draw_on` 뒤로 미룰지는 메인이 정할 일이다. 내려 베기만 데이터로 껐다.
- `boss_brush.gd` `fan()`: `paint_out = true`면 `mix = 1.0`이라 **`paint_spiral`이 무시된다**. 규칙 (b)3의 '회오리 `paint_out, paint_spiral 0.45~0.6`'은 지금 코드에서 순수 바깥 결과 같다. V_storm의 `paint_spiral 0.5`는 효과가 없다. 그래도 storm_blizzard는 머리가 안쪽, 꼬리가 바깥이라 바깥 결도 붓 방향과 거꾸로가 아니어서 그대로 두었다. 나선 결이 필요하면 공용 쪽에서 `paint_out`과 `paint_spiral`을 함께 쓰는 길을 정해야 한다.
- 거인·몸 둘레(`murongxi_storm.tres`, `murongxi_giant_omen.tres`)는 보지도 고치지도 않았다.

## 시험
`test_boss_blizzard`, `test_boss_element`, `test_enemy_attack_fx`, `test_stage_element`, `test_boss_brush`는 45개 중 실패 0이다 (고치기 전과 후 모두, `parallel_gdunit.py --remote-debug`).

다시 찍기 뒤 (V_chop stack, 판 도구 고침): `parallel_gdunit.py --tier full --exact --only test_boss_blizzard test_boss_element test_enemy_attack_fx test_stage_element --shards 1` — 시험 36개, 실패 0.
