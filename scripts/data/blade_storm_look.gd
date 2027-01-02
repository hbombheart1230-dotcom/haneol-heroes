class_name BladeStormLook
extends Resource
## 해일검기 '칼바람' 그림 값 (BladeStormFx). 칼선은 붓 그림만 (해일 칼선 ink_streak·brush_crescent), 몸은 순간이동 벰.

## 잔 칼 칼줄: 가는 흰 붓 줄 그림, 폭(px), 칼마다 줄 수, 남는 시간, 그어지는 시간, 밝기.
@export var streak_tex: Texture2D
@export var streak_w: float = 22.0
@export var streaks_per_cut: int = 2
@export var streak_len_k: Vector2 = Vector2(0.55, 0.95)
@export var streak_time: float = 0.18
@export var streak_reveal: float = 0.04
@export var streak_bright: float = 1.0
## 잔 줄기 밑 먹 그림자 (같은 모양, 조금 넓게; 12-09 Codex '줄기 가장자리 대비'). 투명이면 끔.
@export var streak_shadow: Color = Color(0, 0, 0, 0)
@export var streak_shadow_size: float = 1.3
## 성장 단계(0~4)마다 (사용자 12-10 '검기를 많이 하거나 크게'): 칼마다 줄 수, 줄 폭·마지막 칼 폭 배율. 비면 위 값 그대로.
@export var streaks_by_stage: PackedInt32Array = PackedInt32Array()
@export var streak_w_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var final_w_by_stage: PackedFloat32Array = PackedFloat32Array()
## 0보다 크면 한 칼의 줄을 한 방향으로 묶어 나란히 (줄 사이 = 폭 × 이 값). 0이면 예전처럼 부채 안에 흩음 (12-10 Codex '흩어짐').
@export var streak_bundle: float = 0.0
## 이 단계부터 칼마다 잔상 두 줄 (덩어리 양옆 ghost_gap_px 밖, 가늘게, ghost_delay초 늦게 — 12-10 Codex 제안). -1 = 끔.
@export var ghost_from_stage: int = -1
@export var ghost_gap_px: float = 26.0
@export var ghost_delay: float = 0.15
@export var ghost_bright: float = 0.9
## 이 단계부터 마지막 칼이 X (두 획). 아래 단계는 한 획. -1 = 늘 X.
@export var final_x_from_stage: int = -1
## 단계마다 새로 얹는 모양 (StageLookFx.play_growth, 칼질 시작에 몸 둘레·부채 밖 자리). 비면 없음.
@export var accents: Array[StageAccent] = []
## 마지막 칼 때 얹는 모양 (같은 방식, 자리는 마지막 칼 기준 — 예: 4단계 파도 끝 물마루 띠).
@export var final_accents: Array[StageAccent] = []
## 단계마다 마지막 X 겹 수 (둘째 겹부터 final_pair_ahead×반경씩 앞, 폭 0.8배씩). 비면 1.
@export var final_pairs_by_stage: PackedInt32Array = PackedInt32Array()
@export var final_pair_ahead: float = 0.22
## 타격 자국·퍽 (SkillMultiHit.tick)은 이 칼마다 한 번 (붓 물보라가 쌓여 덮지 않게).
@export var tick_every: int = 3
## 맞은 적 번쩍임은 이 칼마다 한 번 (사이 칼은 꺼서 깜빡이게).
@export var flash_every: int = 4
@export var flash_time: float = 0.05
## 마지막 큰 칼: 초승달 붓 칼자국 폭·시간·그어지는 시간, 해일 부서짐 그림.
@export var final_tex: Texture2D
@export var final_w: float = 110.0
@export var final_time: float = 0.32
@export var final_reveal: float = 0.06
@export var break_vfx: SkillVfxData
## 마지막 칼 밝기·부서질 때 물보라·화면 흔들림 (12-09 Codex: 마지막 칼이 잔 칼과 갈리게). 0·빈 값이면 예전.
@export var final_bright: float = 1.0
## 마지막 두 칼 X 모양 (반경 배율): x = 시작 앞, y = 옆 (양쪽 같게 → 가운데서 엇갈림), z = 끝 앞.
## 12-09 Codex '세로 물기둥처럼 읽힘' → 앞을 가로지르는 넓은 X.
@export var final_x: Vector3 = Vector3(0.15, 0.85, 0.95)
@export var final_spray: SkillVfxData
@export var final_shake: float = 0.0
## 몸: 순간이동 벰 (BodyMotionData BLINK). 비면 제자리.
@export var body_motion: BodyMotionData
## 도중에 떠나면 시전 자리에 남아 이어 베는 그림자 (YiStormShadow). 비면 그림자 그림 없음 (칼은 그대로).
@export var shadow: YiStormShadowData

## 초승달 검기 (12-25 사용자): 있으면 잔 칼·막타를 그림 띠 대신 휜 칼날 한 획으로 긋는다 (YiCrescentFx).
@export var crescent: YiCrescentData
## 환영검기 (01-02): 세 묶음 박자, 막타 빼고 빨리 긋고 빨리 거둔다 (YiStormBurst). 비면 예전 박자.
@export var burst: YiStormBurstData

@export_group("환영검무식 연속 베기 (12-19 사용자 '칼바람은 고정 상태로 칼질만', 참고 느낌·구조만)")
## 켜면 칼마다 짧고 곧은 칼줄 하나를 명중 순간부터 flurry_draw초에 칠한다 (미리 칠하지 않아 한 줄씩 탁탁).
## 각도는 겨눈 쪽 ±flurry_spread_deg 안에 황금비로 흩고, 줄 방향도 엇갈리게 기울인다. 몸은 제자리 (번쩍 없음).
@export var flurry: bool = false
## 칼줄 그림 (곧은 붓 칼빛 한 획, 비면 streak_tex). 굵기 px (막타는 flurry_final_w_k배), 성장 단계 굵기 배율은 streak_w_by_stage 비율.
@export var flurry_tex: Texture2D
@export var flurry_w: float = 26.0
@export var flurry_spread_deg: float = 55.0
## 줄 길이·자리 (반경 비율 x~y), 굵기 배율, 칠하는 시간.
@export var flurry_len_k: Vector2 = Vector2(0.5, 0.7)
@export var flurry_at_k: Vector2 = Vector2(0.3, 0.75)
@export var flurry_w_k: float = 1.0
@export var flurry_draw: float = 0.03
## 칼줄 하나가 다 칠해진 뒤 남는 시간 (몇 줄이 겹쳐 엇갈려 보이되 한 덩어리는 아니게).
@export var flurry_time: float = 0.08
## 줄 기울기 (라디안, 겨눈 방향의 수직에서 ±).
@export var flurry_tilt: float = 0.55
## 막타: 부채 앞을 가로지르는 크고 긴 곧은 한 칼 (길이 반경 배율, 굵기 배율, 칠하는 시간, 남는 시간).
@export var flurry_final_len_k: float = 1.45
@export var flurry_final_w_k: float = 2.0
@export var flurry_final_draw: float = 0.09
@export var flurry_final_time: float = 0.3
## 막타 큰 칼 뒤 끝 해일 물띠가 이만큼 늦게 (큰 칼이 먼저 읽히게, astra 12-19 40~60ms).
@export var flurry_wave_after: float = 0.05
## 칼줄 기울기를 좌상향·우상향 번갈아 (± flurry_tilt 둘레 ±flurry_tilt_jitter), 다섯 칼에 하나는 옆(flurry_side_deg)까지 — 220° 판정 옆 명중 설명.
@export var flurry_tilt_jitter: float = 0.22
@export var flurry_side_every: int = 5
@export var flurry_side_deg: Vector2 = Vector2(70, 85)
## 잔 칼 밝기 (막타가 가장 밝게).
@export var flurry_bright: float = 1.05
## 잔 칼 밑 남색 먹 (astra 12-19 '흰 막대 → 먹 밑획·갈라진 붓끝'): 흰 획보다 넓게 같은 진행률로 자람.
@export var flurry_shadow: Color = Color(0.16, 0.22, 0.34, 0.85)
@export var flurry_shadow_size: float = 1.75
@export var flurry_final_bright: float = 1.4
@export_group("막타 검기 한 획 (12-20 사용자 '파도 덩어리 말고 확 그려지는, 순신에서 앞으로 뻗는 큰 파도 같은 검기')")
## 켜면 (사임당식) 막타는 끝 해일 띠·큰 칼 대신 영웅 → 앞으로 뻗는 큰 파도 모양 검기 한 획 (판정 그대로, 그림만).
## 막타 판정 순간이 정점이 되게 미리 그어진다 (YiSwingStroke.paint, 0.24초). 길이 = 반경 × final_stroke_len_k.
## 사임당식 잔 칼 띠 (비면 맞음 띠 swing_hit): 0.24초에 그어지되 빨리 말라야 칼 수십 개가 겹쳐 덩어리 지지 않는다 (12-20).
@export var flurry_swing: SwingStripData
@export var final_stroke: bool = false
@export var final_stroke_tex: Texture2D
@export var final_stroke_w: float = 150.0
@export var final_stroke_len_k: float = 1.6
@export var final_stroke_bright: float = 1.3
## 막타 한 획 기울기 (rad, 부채 가운데 기준): 0이면 영웅 → 앞 곧게 (기둥처럼 보임), 기울이면 부채를 가로지르는 벰 (12-21).
@export var final_stroke_tilt: float = 0.0
## 회색 그을음 (마른 먹 번짐, 20.16 막타 느낌): 검기 밑에 먼저 그어지는 넓은 먹 윤곽 색·굵기 배율.
@export var final_soot: Color = Color(0.2, 0.22, 0.25, 0.6)
@export var final_soot_k: float = 1.35
@export_group("막타 훑기 (12-21 사용자 '부채꼴로 한 번 훑기: 찌르며 생기고, 부채꼴로 그리고, 스윽 빠지고')")
## 켜면 (사임당식 + final_stroke) 막타 한 획이 YiSweepStroke로 찌르기 → 부채 훑기 → 꼬리부터 빠짐 (그림만, 판정 순간 = 훑기 가운데).
@export var final_sweep: bool = false
## 훑는 부채 각도 (도, 0 = 칼바람 판정 부채 cone_deg), 찌르기·훑기·빠짐 초, 훑은 자리 붓 자국 진하기.
@export var sweep_deg: float = 0.0
@export var sweep_in: float = 0.08
@export var sweep_time: float = 0.14
@export var sweep_out: float = 0.25
@export var sweep_trail_a: float = 0.3
