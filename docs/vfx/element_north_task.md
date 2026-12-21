# 북방 대장 원소 마무리 — 클라우드 일꾼 할 일 (12-21)

규칙: `docs/vfx/enemy_art_rules.md` (적장 새 그림 규칙·점검표 10줄). 재는 도구 `tools/shots/tex_measure.py <png...>`.
가지 `fx/element-north-1221`. 스위치 '대장 원소' = 환경 변수 `HH_BOSS_ELEMENT=0`(지금)/`1`(새로).

## 대상
| 대장 | 판 인자 | 원소 데이터 | 새 그림 |
|---|---|---|---|
| 갈다합 (눈) | `gyeongbokgung_1433 res://data/enemies/jurchen_chieftain.tres 0` | `data/vfx/element/galdahap_snow.tres` (+ `_troop`) | `assets/vfx/enemy/galdahap_hero/snow/slam_snow.png`(도끼 내려찍기 고리), `snow_flurry.png`(눈 획 body) |
| 이만주 (얼음) | `four_garrisons_1443 res://data/enemies/four_garrisons_chief.tres 0` | `data/vfx/element/limanju_ice.tres` (+ `_troop`) | `limanju_hero/ice/spin_ice.png`(둥근 베기 고리), `ice_flurry.png`(얼음 획 body), `*_ice.png`(갈색→회청 사본) |

## 할 일
1. **같은 칸 판:** `tools/shots/boss_fx_board.gd`를 HH_BOSS_ELEMENT=0과 1로 찍으면 지금은 장면 박자가 달라 같은 칸 번호가 다른 순간이다 (seed(5)는 있음). 원인을 찾아 두 모드가 같은 순간을 같은 칸에 찍게 고친다 (원소 쪽 무작위가 전역 randf를 먹는지, 실제 시계를 쓰는지 등 — 효과 무작위는 VfxRng, 시간은 GameTime 규칙). 판정·박자·수치는 손대지 않는다. 파일 400줄 이하.
2. 두 대장 × 두 모드를 찍고 기술마다 **같은 칸 전후 판**(위 지금, 아래 새로, 33ms 칸 예고~마름)을 `build/element_north_boards/<대장>_<기술>.png`로 만들어 커밋한다 (build/가 무시되면 `docs/vfx/boards/`).
3. 새 그림이 쓰이는 기술마다 점검표 6~9를 판으로 확인해 표로 적는다: 6 +0~33ms에 절반 이하·먹→색→빛 차례, 7 꼬리·얇은 곳부터 마름, 8 몸이 그림 사이로 보임·연타에 진한 터짐 2장 넘게 안 겹침, 9 그리기 호출(godot.log의 `BOSSFX <기술> draws_avg/max`) 지금 → 새로.
4. X인 줄이 있으면 데이터만으로 고친다 (`paint_sweep/paint_from/paint_out/paint_spiral`, `width_px`·`tail_w`·`tip_w`·`hold`·`dry`·`echo_delay`·`strokes_by_tier`, 고리 반지름). 그림 결 방향이 붓 방향과 거꾸로면 결 값을 뒤집는다. 공용 코드(`boss_element_set.gd`, `enemy_attack_fx.gd`, `boss_brush.gd`, `boss_fx_frame.gd`, element_stroke 계열)는 고치지 말고 적어만 둔다.
5. 시험: `tests/test_boss_snow.gd`, `test_boss_ice.gd`, `test_boss_element.gd`, `test_enemy_attack_fx.gd`, `test_stage_element.gd` 통과 (gdUnit에 `--remote-debug tcp://127.0.0.1:0`).
6. 결과 표를 `docs/vfx/element_north_result.md`에: 대장·기술 / 그림마다 나타나는 방식 / 점검표 6·7·8·9 / 고친 것. 금지: 보라, 예고 모양 안 빨강, 맨 도형, 순신 쪽빛.
