# cloud-worker 일감 2: 적장 새 그림 무게 — art_layers 켜기 (12-21)

저장소 CLAUDE.md 규칙 그대로 (400줄, 수치는 .tres). 판정·숫자·시간·나타남 속도(draw-on 시간·곡선)는 바꾸지 않는다. 그림 파일도 건드리지 않는다.
공용 코드(scripts/data/boss_element_set.gd 등)는 고치지 않는다 — 데이터(.tres)와 시험만.

## 배경
판(85f86d3f)에서 새 그림이 원래 그림보다 가볍게 읽힌다 (astra: 와키 부채·구루시마 화포/물때 '무게 걸림', 와키 갈고리 띠는 얇은 회색 줄·물림은 작은 갈색 얼룩).
공용 43e6e60e가 BossElementSet.art_layers 를 더했다: 켜면 art_swap 본의 decal_layers·ink_shadow·ink_shadow_size 가 원래 그림 값 대신 들어간다 (tests/test_boss_element.gd 172줄 근처 참고).
원래 와키 그림들은 ink_shadow = Color(0.06,0.04,0.03,0.4), size 1.1 (data/vfx/enemy/waki_fx.tres) — 새 그림 모양과 안 맞는 그림자가 깔리거나, 본 기본값(그림자 없음)이면 먹 덩어리가 빠진다.

## 할 일
1. data/vfx/element/waki_wind.tres, data/vfx/element/kurushima_typhoon.tres 에 `art_layers = true`.
2. 그림 있는 본마다 (와키 V_fan·V_gale·V_flag·V_hook·V_bite, 구루시마 V_cres·V_cannon·V_whirl·V_hook·V_bite) 다음을 적는다:
   - decal_layers = 1 (겹 늘리지 않음 — '한 순간 큰 그림 1장' 규칙)
   - ink_shadow = Color(0.04, 0.04, 0.04, 0.55), ink_shadow_size = 1.05 — 새 그림과 같은 모양 먹 그림자로 무게(먹 덩어리)를 더함. 구루시마는 Color(0.05,0.07,0.05,0.55) (회록 쪽 먹).
   - 예외: 와키 V_bite·구루시마 V_bite(물림)·V_flag(조각)는 작은 조각이라 그림자 알파 0.45.
3. tests/test_boss_new_art.gd 에 시험 하나: 두 세트 art_layers 켜짐, 스위치 켬에서 갈아 끼운 사본의 decal_layers==1·ink_shadow.a>=0.45, 끔이면 원래 그림 값 그대로.
4. 데이터 파일 머리 주석에 한 줄 (12-21 무게: art_layers, 그림자 알파 0.55·크기 1.05).
5. 이 파일(docs/tasks/new_art_weight_1221.md)은 마지막 커밋에서 지운다.
커밋 메시지는 한국어, 'feat(boss element 12-21): ...'.
