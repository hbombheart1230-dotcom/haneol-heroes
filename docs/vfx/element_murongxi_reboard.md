# 모용희 판 다시 찍기 (12-21)

앞 일감(`element_murongxi_result.md`)은 같은 칸 판 도구 고침(ShotFixed, `tools/shots/shot_fixed.gd`) 전에 찍어 두 모드의 장면이 달랐다. 이제 가지에 그 고침이 있다.
1. `tools/shots/element_pair_board.py`와 `element_north_result.md`의 방법 그대로 모용희 판을 다시 찍어 `docs/vfx/boards/murongxi_<기술>.png`를 바꾼다: 칼 휘두르기, 눈보라 고리, 방패 성벽, 천왕 눈보라, 갈고리 당기기, **내려 베기**(새: `slam_art` = chop_blizzard, 지금 그림이 없는 SLAM).
2. move_name 없는 버릇 기술(M_hook·M_shove)과 내려 베기(M_chop)는 판 도구 쪽에서 찍히게 한다 (예: 판 도구가 resource_name이나 sub_resource id로도 고르게, 또는 HH_BOARD_ONLY에 번호). 게임 데이터의 이름은 바꾸지 않는다.
3. 점검표 6~9 표를 `element_murongxi_result.md`에 고쳐 쓴다 (내려 베기 줄 추가). X면 데이터만 고침. 공용 코드·거인·몸 둘레는 손대지 않음.
4. 시험 test_boss_blizzard·test_boss_element·test_enemy_attack_fx·test_stage_element 통과.
