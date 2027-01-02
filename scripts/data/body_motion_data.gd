class_name BodyMotionData
extends Resource
## 기술 쓸 때 영웅 몸이 직접 치는 모습 (사용자 2026-12-08 '영웅이 직접 치는' 모션, 순신 1번 4타·반격에서 고름).
## 그림만 바꾼다: 판정·피해·플레이어 자리(맞는 자리, 카메라)는 그대로이고 몸 그림(PlayerView)만 돌거나 번쩍 옮겨 간다.
## SkillDef.body_motion에 붙인다. 비우면 예전 시전 동작 그대로 (18.3: 시험 스위치 뺌, 영웅 파일 값 고정).
## 실행은 BodyMotion.

enum Kind {
	SPIN,  ## 몸 돌려 베기: anims[0] 동작 + spin_sec초 동안 바라보는 쪽부터 한 바퀴 (휘감는 그림과 같은 쪽으로).
	BLINK,  ## 순간이동 세 벰: 벰마다 그 쪽으로 blink_px 앞에 번쩍(지나간 길 붓 자국) + anims[k] 동작, 끝나면 제자리.
	LUNGE,  ## 내딛어 베기: 기술이 정한 쪽으로 몸 그림이 lunge_px 내딛었다 돌아옴 (평타 내딛기 곡선) + anims[0].
	LEAP,  ## 뛰어올라 내리찍기: anims[0](뜀)으로 leap_up초 동안 몸 그림이 leap_px 떴다가 내려오며 anims[1] (착지 = leap_up초).
}

@export var kind: Kind = Kind.SPIN
## 몸 동작 이름 (SPIN·LUNGE는 [0]만, BLINK는 벰 k마다 anims[k % 크기], LEAP는 [0] 뜀 · [1] 내리찍기).
@export var anims: Array[StringName] = [&"attack3"]
@export_group("몸 돌려 베기 (SPIN)")
## 한 바퀴 시간(초)과 나눠 도는 칸 수 (8 = 8방향 시트).
@export var spin_sec: float = 0.32
@export var spin_steps: int = 8
@export_group("순간이동 세 벰 (BLINK)")
## 벰 하나에 머무는 시간(초). 벰의 판정 시각(cut_gap)과 따로 — 몸이 읽힐 만큼 (견본 12-07: cut_gap 0.08의 두 배).
@export var blink_step: float = 0.16
@export var blink_speed: float = 1.0  ## 벰 동작의 빠르기 배 (당김은 그대로)
## 시전 자리에서 벰 쪽으로 몸이 나타나는 거리(px).
@export var blink_px: float = 120.0
## 마지막 벰 뒤 제자리로 돌아오기까지 더 기다리는 시간(초).
@export var blink_return: float = 0.05
## 번쩍 옮겨 갈 때 지나간 길 붓 자국 (비면 영웅 회피 자취 그림 DashStyleData.path_strip).
@export var streak_tex: Texture2D
## 끄면 지나간 길 붓 자국 없음 (반격 울돌목: 돌진 자취가 본 그림과 겹 종류를 늘림, 사용자 12-14 '가').
@export var streak_on: bool = true
@export var streak_width: float = 34.0
@export var streak_time: float = 0.18
## 벰마다 아주 짧은 멈칫 (실제 초, 게임 시간 GameTime.stop — 판정·무적은 게임 시간이라 그대로). 0 = 없음 (사용자 18.2 '순식간').
@export var blink_hold: float = 0.0
@export var blink_hold_scale: float = 0.05
## 몸이 떠나는 자리마다 잔상 하나 (DashLookFx.leave_at, 내닫기 잔상과 같은 색·수명). 끄면 붓 자국만.
@export var blink_ghost: bool = false
## 동작마다 시작 칸 (칼이 앞을 지나는 때에 맞춤, 칸 하나 = 시트 한 칸). 비면/ -1 = cast_lead로 (칼끝 표 33).
@export var anim_from := PackedInt32Array()
## 3D 몸은 attack·attack2·attack3 대신 storm1·2·3 동작으로 (칼바람 전용, 29의 동작; 평타는 그대로). 2D 시트는 원래 이름.
@export var rig_alias: bool = false
## 몸이 번쩍 옮겨 다니며 도는 반각(도). 0 = 부채 각 × 0.35 (옛 방식). 29는 77.
@export var blink_half_deg: float = 0.0
## 끝 동작(당김)이 앞을 지나기까지 초: 마지막 벰은 anims 끝 동작을 0번 칸부터 (칼바람 막타 앞 당김). 0 = 안 씀.
@export var pull_lead: float = 0.0
## 당김의 3D 동작 (Live3DHeroData clip 이름, 비면 끝 동작 그대로)과 그때 몸이 옮겨 설 거리 px (< 0 = blink_px).
@export var pull_rig: StringName = &""
@export var pull_sheet: StringName = &""  ## 당김의 구운 동작 (그림자가 쓴다, 비면 끝 동작)
@export var pull_px: float = -1.0
@export var pull_tail: float = 0.05  ## 앞을 지난 뒤 그 자세로 더 있는 초
## 순간이동 잔상 색·처음 진하기 (먹빛: 물빛 바닥에서도 읽히게; a < 0이면 내닫기 잔상 색).
@export var blink_ghost_color: Color = Color(0.08, 0.07, 0.12, 0.7)
@export var blink_ghost_life: float = 0.4
@export_group("내딛어 베기 (LUNGE)")
@export var lunge_px: float = 46.0
@export var lunge_out: float = 0.07
@export var lunge_back: float = 0.22
## 동작 길이(초).
@export var swing_sec: float = 0.3
@export_group("뛰어올라 내리찍기 (LEAP)")
## 뜨는 높이(px)와 떠 있는 시간(초) = 착지 시각. 판정이 착지에 맞춰 늦게 나가는 기술(QuakeSkill.land_delay)은 이 값과 같게.
@export var leap_px: float = 48.0
@export var leap_up: float = 0.1
## 뜀 동작을 이 칸부터 lift_frame까지 leap_up초에 훑는다 (-1이면 첫 칸부터 제 빠르기, 예전). 광개토 runandleap: 5 박차기 → 8 공중 (12-10 '뇌진격 뜀이 서 있는 칸만 보임').
@export var leap_from_frame: int = -1
@export var leap_peak_frame: int = -1
## leap_up은 착지 = 피해 시각(QuakeSkill.land_delay)이라 그림만 바꿀 땐 그대로 둔다. 몸이 떠오르는 몫 (leap_up 중 앞쪽 비율, 나머지는 내려오기): 한 칸에 확 뜨고 내리던 것 대신 부드럽게 (그림만). 0이면 예전처럼 한 번에.
@export_range(0.0, 1.0) var leap_rise_share: float = 0.0
