# cloud-worker 일감: 적장 새 그림 5~10 연결 + 1~4 무게 (12-21)

저장소 CLAUDE.md 규칙을 지킨다 (파일 400줄 이하, 수치는 .tres, 새 .gd면 .gd.uid도 커밋). 그림 판정·숫자 판정·시간은 바꾸지 않는다 — 그림(텍스처)과 나타남 모양만.
효과 무작위는 VfxRng만. 보라·빨강 금지. 새 그림 파일은 이미 커밋돼 있다 (.import 포함) — 그림 파일을 새로 만들거나 고치지 않는다.

## (가) 5~10 연결 — 스위치 '대장 원소' 켬(HH_BOSS_ELEMENT=1)에서만 바뀌게 (끔 = 지금 그대로)
와키: data/vfx/element/waki_wind.tres 의 art_swap (scripts/data/boss_element_set.gd swap_art 참고. 템플릿에 decal 있으면 그림까지 바뀜, 3연 베기 V_fan 이 예)
| 원래 그림 (data/vfx/enemy/waki_fx.tres) | 새 그림 |
|---|---|
| assets/vfx/enemy/waki/gale_ring.png (칼바람 쓸기) | assets/vfx/enemy/waki/wind/wind_gale.png — 12시에서 굵게 시작해 시계 방향 330°. paint_sweep≈0.92, 결 방향 맞게 |
| assets/vfx/enemy/waki/flag_burst.png (군기 꽂기) | assets/vfx/enemy/waki/wind/wind_flagburst.png — 바람 조각 9개, 가운데 비움. paint_out=true |
| assets/vfx/enemy/waki/hook_band.png (갈고리 띠) | assets/vfx/enemy/waki/wind/wind_hookband.png — 1024x256, 왼쪽 굵게(몸 쪽) → 오른쪽 바늘 끝(갈고리 끝). 원래 띠와 같은 +x 방향 |
| assets/vfx/enemy/waki/hook_snap.png (갈고리 물림) | assets/vfx/enemy/waki/wind/wind_hookbite.png — 세 획이 가운데로. paint_out=false(바깥→안) |
| waki_wind.tres 의 wind_cut.png · wind_streaks.png · wind_stroke.png (바람 줄·띠) | assets/vfx/enemy/waki/wind/wind_band.png 한 장으로 (빛 0.25→0.04). wind_mark.png 는 쓰임새 보고 띠가 맞으면 같이, 아니면 그대로 두고 요약에 적기 |
와키 그림은 회색 명도 → 기존 ramp waki_deep 로 물듦 (wind_fan 과 같게).

구루시마: data/vfx/element/kurushima_typhoon.tres
| 지금 | 새 그림 |
|---|---|
| t_hook typhoon/hook_band.png | typhoon/typhoon_hookband.png (회록, 너울 + 끝 말림, 왼쪽 굵게) |
| t_bite typhoon/hook_bite.png | typhoon/typhoon_hookbite.png (회록, 세 획 끝 말림) |
| t_rain typhoon/typhoon_rain.png | typhoon/typhoon_rainband.png (회록, 비바람 띠 + 빗줄기) |
구루시마는 ramp 없음 — 그림이 이미 회록으로 구워져 있다.
옛 그림 파일이 어디에도 안 쓰이게 되면 지운다(.import 같이). 다른 대장·영웅이 쓰면 둔다 (예: kurushima_typhoon.tres 가 waki wind_stroke 를 씀 — 쓰임 확인).

## (나) 1~4 무게 (astra: 지금보다 가벼움) — 나타남 속도(draw-on 시간·곡선)는 사임당 값 그대로, 바꾸지 않는다
- 와키 3연 베기 V_fan: 크기 +30% (부채 호 반지름은 판정 호에 맞게 유지 — 크기를 키우면 위치·회전 맞추기), 짙은 먹 대비 올림 (glow 0.1 → 0.05 이하), 사라지기 시작 +100ms 까지 늦춤 (유지 필드가 있으면).
- 구루시마 화포 V_cannon: 크기 +30%, 유지 +100ms.
- 구루시마 물때 V_whirl: 크기 +20~35%, 회록 밝기 +25% 는 그림이 아니라 modulate/glow_color 로 (밝은 쪽만, 물 위에서 읽히게).
- 구루시마 뱃칼 V_cres: 크기 +40%, 뱃칼 동안(+0~100ms) 아래 태풍 결(비바람 줄/arc 층) 투명 −30%.
필드가 없으면 새 필드를 만들지 말고 있는 것(size, glow, modulate, life 등)으로만. 못 하는 항목은 요약에 이유를 적는다.

## (다) 테스트
- tests/test_boss_new_art.gd 에 5~10 연결 확인 추가 (원래 → 새 그림, 끔이면 원래 그대로), 점검표 그림 목록에 새 8장 추가.
- tests/test_boss_typhoon.gd 의 hook/bite/rain 경로 기대값 갱신.
- 로컬에서 gdUnit 돌릴 수 있으면: test_boss_new_art, test_boss_typhoon, test_boss_brush, test_boss_element* 만 (--remote-debug tcp://127.0.0.1:0).
- README.md "적장 새 그림 12-21" 줄에 5~10 (프롬프트 build/enemy_art_1221/prompts/{waki_gale,waki_flag,waki_hookband,waki_hookbite,kur_hookband,kur_hookbite,kur_rain,waki_windband}.txt, 손질: 감마·자름·회록 물들임) 추가.
커밋 메시지는 한국어, 'feat(boss element 12-21): ...'.
- 마지막 커밋에서 이 파일(docs/tasks/new_art_wire_1221.md)은 지운다.
