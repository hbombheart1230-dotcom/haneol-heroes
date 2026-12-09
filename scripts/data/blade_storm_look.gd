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
## 마지막 엇갈린 두 칼을 띠 대신 통째 그림으로 (띠는 머리만 보여 초승달로 안 읽힘, 12-09 Codex). 비면 끔.
## 반경 × final_cross_ahead 앞에서 ±final_cross_deg로 돌려 두 장 (가운데서 엇갈림).
@export var final_cross: SkillVfxData
@export var final_cross_deg: float = 40.0
@export var final_cross_ahead: float = 0.5
## 초승달 그림의 활 자리가 그림 가운데보다 앞이라 (brush_crescent ≈ 지름의 0.3), 그만큼 뒤로 물려 두 활이 한 점에서 엇갈리게 (px).
@export var final_cross_back: float = 0.0
@export var final_spray: SkillVfxData
@export var final_shake: float = 0.0
## 몸: 순간이동 벰 (BodyMotionData BLINK). 비면 제자리.
@export var body_motion: BodyMotionData
