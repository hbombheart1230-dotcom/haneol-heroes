# 모용희 눈보라 — 클라우드 일꾼 할 일 (12-21)

규칙: `docs/vfx/enemy_art_rules.md`. 재는 도구 `tools/shots/tex_measure.py`. 앞 일감 `docs/vfx/element_north_task.md`의 판 도구 고침(같은 칸)이 가지 `cw/element-north-finish-1221`에 있으면 그걸 먼저 합친다(머지).
판 인자: 무대·적 = `yodong_murongxi.tres`가 나오는 판 (`data/stages/`에서 찾기) `res://data/enemies/yodong_murongxi.tres 0`, 환경 `HH_BOSS_ELEMENT=0/1`, `HH_BOARD_READS=1`, `HH_BOARD_CLIP=1`.

## 할 일
1. `godot --headless --import`로 새 그림(`assets/vfx/enemy/murongxi_hero/blizzard/*.png`, `assets/concept/vfx_src/enemy/north_mu_*.png`)의 .import와 `tests/test_boss_blizzard.gd.uid`를 만들어 같이 커밋.
2. 시험: `test_boss_blizzard`, `test_boss_element`, `test_enemy_attack_fx`, `test_stage_element`, `test_boss_brush` 통과 (`--remote-debug tcp://127.0.0.1:0`). 실패면 데이터(`data/vfx/element/murongxi_blizzard*.tres`, 시험)만 고친다.
3. 지금/새로 같은 칸 전후 판을 기술마다 (`칼 휘두르기`, `눈보라 고리`, `방패 성벽`, 갈고리 당기기, `천왕 눈보라`) 만들어 `docs/vfx/boards/murongxi_<기술>.png`로 커밋.
4. 점검표 6~9를 판으로 확인해 `docs/vfx/element_murongxi_result.md`에 표로: 6 +0~33ms에 절반 이하·먹→색→빛, 7 꼬리부터 마름, 8 몸이 그림 사이로 보임, 9 `BOSSFX` draws_avg/max 지금 → 새로. 회오리 결(`paint_out`·`paint_spiral`·`paint_from`)이 그림 붓 방향과 거꾸로면 데이터로 뒤집는다.
5. 손대지 말 것: 공용 코드(`boss_element_set.gd`, `enemy_attack_fx.gd`, `boss_brush.gd`, `boss_fx_frame.gd`, element_stroke 계열), 거인·몸 둘레(`murongxi_storm.tres`, `murongxi_giant_omen.tres`, giant 관련) — 다른 세션 것. 판정·박자·수치·예고 모양 그대로. 보라·예고 안 빨강·맨 도형 금지.
