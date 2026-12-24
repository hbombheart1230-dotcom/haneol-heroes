class_name GuardIconData
extends Resource
## 머리 위 막힘 방패 (사용자 20.10 "방패나 이런거 머리위에", 메인 12-17): 우두머리·정예 이상이 막는 동안 머리 위 작은 붓 방패,
## 막힌 타마다 한 번 뛴다. 방패가 뜬 적은 몸 위 표시(회색 먹 획·'막힘' 글자)를 그리지 않는다.

const PATH := "res://data/feel/guard_icon.tres"

@export var texture: Texture2D
## 방패 그림 지름 (px, 화면 기준 — 몸 크기와 무관하게 같은 크기로 읽히게).
@export var size_px: float = 54.0
## 그림 머리 위로 띄우는 거리 (px).
@export var gap_px: float = 6.0
## 화면 위 칸(HUD) 피하기: 방패 위 끝이 화면 높이의 이 몫보다 위로 가면 머리 옆 머리 높이로.
@export var hud_frac: float = 0.13
## 머리 옆으로 옮길 때 몸 그림 반 너비 = 몸 반지름 × 그림 배율 × 이 값.
@export var hud_side_k: float = 1.3
## 거인: 머리뼈 끝에서 이만큼 (방패 크기의 몫) 위 — 투구 뿔을 넘게.
@export var bone_lift: float = 1.5
## 그림 칸 높이 중 머리까지 쓰는 몫 (구운 칸 위쪽 빈 둘레를 깎음).
@export var head_trim: float = 0.9
@export var alpha: float = 0.95
## 나타남·사라짐 (초, 실제 시간).
@export var fade_time: float = 0.12
## 막힌 타 한 번: 이 배율까지 커졌다 돌아옴 (실제 초).
@export var pulse_scale: float = 1.45
@export var pulse_time: float = 0.22
## 뛸 때 한지빛으로 밝아지는 정도 (modulate, 1 = 그대로).
@export var pulse_bright: float = 1.35
## 군기 줄: 방패에서 세운 것(군기)까지 가는 줄 (BossGuardTether, 0이면 줄 없음).
@export var tether_width: float = 4.0
@export var tether_color: Color = Color(0.95, 0.91, 0.82, 0.55)
## 정예 이상만 (TierLookData.tier: 0 졸병, 1 정예, 2 중간 우두머리, 3 우두머리). 졸병 방패병은 들고 있는 방패 그림으로 읽힌다.
@export var min_tier: int = 1
## 중장(슈퍼아머 방패병·무사)도 받나 (사용자 '대장' = 정예·중장·대장).
@export var heavies: bool = true

static var _cached: GuardIconData


static func get_default() -> GuardIconData:
	if _cached == null:
		_cached = load(PATH) as GuardIconData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GuardIconData.new()
	return _cached


static func enabled() -> bool:
	return get_default().texture != null
