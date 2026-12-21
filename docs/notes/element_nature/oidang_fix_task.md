# 오이당 새 이끼 그림 2회차 손질 (cloud-worker 일감, 12-21)

규칙: `docs/notes/element_nature/enemy_art_rules.md` (특히 (b) 넣는 법 4~7, (c) 점검표 10줄). 재기: `python tools/vfx/tex_measure.py <png>`.
1회차 결과: `docs/notes/element_nature/astra_oidang_r1.md` (astra FAIL 3개).

## 지금 상태
- 원소 세트 `data/vfx/element/oidang_moss.tres`: art_swap = swipe.png → V_fan(`assets/vfx/enemy/oidang/moss/moss_fan.png`), spit.png → V_burst(moss_burst), ground.png(착지 진흙) → V_land(moss_land). 스위치 '대장 원소'(BossElementSwitch) 새로일 때만.
- 착지: `scripts/combat/enemy_leap.gd`(land)·`scripts/combat/fixed_giant.gd`(_hop_landed)가 `BossElementFx.swap_any` → `BossBrush.adopt` → `Feedback.vfx_burst`.
- `BossElementSet.swap_art`(scripts/data/boss_element_set.gd)은 원래 SkillVfxData를 복제해 GRAIN(paint_*)·ART(decal, strip, decal_spin, glow_color, glow)만 옮긴다. **이 파일·enemy_attack_fx.gd·boss_element_fx.gd·boss_brush.gd는 공용 코드 — 고치지 말 것.** 데이터·오이당 전용 파일·시험으로만.

## 고칠 점 셋
1. **착지가 검은 웅덩이** (astra 판 3): moss_land가 거의 검게 칠해짐. 원인 찾기: `data/vfx/enemy/oidang_land_mud.tres`·`oidang_hop_thud.tres`의 값 중 decal 밝기·색을 정하는 것(예: color·decal_layers·glow·ink 밝기, `scripts/fx/vfx_decals.gd`의 `ink_color(br, …)` 쪽)이 복제에 남는지. 공용 코드를 안 고치고 푸는 길: 예) 원소 세트에 V_land를 '착지 전용 SkillVfxData 통째'로 두는 대신, 오이당 cc_frog 데이터의 leap_land_vfx를 그대로 두고 ART에 들어가는 값만으로 밝기가 맞게 V_land 값을 고르기, 또는 decal 밝기를 정하는 값이 ART 밖이면 그 사실과 최소 공용 고침 제안을 보고에 적기(고치지는 말 것).
2. **'+0' 칸 셈**: `tools/shots/boss_fx_board.gd` 클립(HH_BOARD_CLIP=1)은 예고 동안 2칸마다 1장, 친 뒤 132칸(66장). 1회차 판은 '친 칸 = 전체 장수 − 66'으로 셈. 이 셈이 맞는지 코드로 확인하고, 틀리면 맞는 칸으로 다시 판을 만든다. 맞으면 후려치기 '+0에 거의 다 보임'은 실제 — 그때는 사임당 값(draw_on 0.24·곡선)은 그대로 두고 그림 쪽(V_fan의 paint_from/paint_sweep 방향이 그림의 굵은 끝 → 가는 끝과 같은지, 그림 위 = -y)을 확인.
3. **침 방향**: moss_burst는 오른쪽(+x)에 큰 조각이 몰린 그림. 침 터짐이 침 날아온 방향(또는 영웅 쪽)을 향하게 V_burst 쪽 값(decal_align 등 SkillVfxData 값)으로 맞출 수 있는지 — ART에 없는 값이면 원래 V_spit(`data/vfx/enemy/oidang_hero_fx.tres`)의 값이 남는다는 점에 주의. '지금'(스위치 끔) 모습은 바뀌면 안 됨.

## 확인 (클라우드 안에서)
- 시험: `tests/test_boss_nature.gd`, `tests/test_stage_element.gd`, `tests/test_boss_element.gd`, `tests/test_boss_brush.gd` (gdUnit, `--remote-debug tcp://127.0.0.1:0`). 스위치 끔 = 예전 그대로를 지키는 시험이 통과해야 함.
- 판: `godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_fx_board.gd -- <out> chochungdo res://data/enemies/cc_frog.tres 0` 를 HH_BOSS_ELEMENT=0 / 1, HH_BOARD_CLIP=1, HH_BOARD_SPOT=340 로 두 번 (xvfb, opengl3). 기술별 33ms 위 지금/아래 새로 판(친 칸 −1 ~ +8)을 `docs/cap/element_nature_12-21/r2_*.png`로 커밋 (2000px 폭 이하).
- 정예 빌린 원소 확인 판 하나: 초충도 무대 정예(예: cc_mantis 등 garden_fx 쓰는 적) 기술 하나, 새로에서 이끼 예고 기운이 보이는지.
- 점검표 (c) 1~9를 그림·판마다 표로 `docs/notes/element_nature/oidang_r2_report.md`에 (10번 그림 검사·Codex는 밖에서 함).
- BOSSFX 줄(그리기 호출 평균·최대) 지금 → 새로를 보고에.

## 하지 말 것
- 새 그림 만들기(이미지 생성) 없음. 공용 코드 고침 없음. 난이도·판정·박자·수치·예고 모양 그대로. 보라·빨강 없음. 파일 400줄 이하.
