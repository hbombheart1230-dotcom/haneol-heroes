class_name SetPieceMomentData
extends Resource
## 역사 장면을 '한 순간'으로 (12-16 사용자 "좀 크게크게"): 모든 장면에 같은 세 겹 — 쌓임(가장자리 먹 어둠이 차오름) →
## 정점(화면을 가로지르는 먹 물결 + 붓 고리 + 흔들림·큰 북) → 뒤끝(바닥에 남는 먹 자국이 천천히 바램).
## 그림만 — 판정·피해·박자는 건드리지 않는다. 시간 u는 AllyShow 것 (치는 순간 0).

@export_group("가장자리 어둠")
## 화면 가장자리 먹 어둠 (가운데로 갈수록 투명). 폭 = 화면 짧은 변의 비율.
@export var vignette_color: Color = Color(0.03, 0.04, 0.08, 0.42)
@export var vignette_width: float = 0.22
## 정점에서 한 번 더 짙어지는 몫 (곱).
@export var vignette_peak: float = 1.35
## 친 뒤 바래는 시간(초).
@export var vignette_fade: float = 1.2

@export_group("정점 물결")
## 화면을 가로지르는 먹 물결: 장면 자리를 지나 화면 폭 전체로 wave_time초에 번지고 바랜다 (아틀라스 trail 칸).
@export var wave_color: Color = Color(0.16, 0.22, 0.4, 0.55)
@export var wave_time: float = 0.55
@export var wave_height: float = 150.0
## 물결 붓 그림 (비면 아틀라스 trail 칸). 줄 수: 가운데 줄 위아래로 wave_rows줄이 조금씩 늦게 번진다.
@export var wave_tex: Texture2D
@export var wave_rows: int = 1
## 붓 고리: 장면 자리에서 화면 폭 ring_reach배까지 퍼진다.
@export var ring_tex: Texture2D
@export var ring_color: Color = Color(0.2, 0.28, 0.5, 0.6)
@export var ring_reach: float = 0.6
@export var ring_time: float = 0.5
## 정점 흔들림(트라우마 덧) · 큰 소리 (Feedback.play 이름, 비면 없음).
@export var peak_shake: float = 0.35
@export var peak_sfx: StringName = &"gugak_big"
@export var peak_pitch: float = 0.85

@export_group("뒤끝 먹 자국")
## 바닥(적·영웅 몸 아래)에 남는 먹 자국: 장면 자리 둘레 + 물결 줄을 따라 splat_count개.
@export var splat_tex: Texture2D
@export var splat_count: int = 14
@export var splat_size: Vector2 = Vector2(70, 150)
@export var splat_color: Color = Color(0.06, 0.07, 0.12, 0.5)
## 자국이 다 찍히는 데 걸리는 시간, 남았다가 바래는 시간(초).
@export var splat_spread_time: float = 0.25
@export var splat_life: float = 1.8
## 장면마다 제 끝 자국 (12-17 효과 뿌리 3부 '끝 자국이 다 같은 검은 먹 튐'): 비어 있지 않으면 splat_tex 대신 이 그림들을 돌아가며.
@export var splat_arts: Array[Texture2D] = []
## 자국 납작함 (높이/너비), 사는 동안 떠오르는 거리(px — 불씨·꽃잎은 오르고, 바닥 자국은 0).
@export var splat_squash: float = 0.62
@export var splat_rise: float = 0.0

@export_group("정점 빛")
## 정점에 더하기 빛 (12-17 '빛이 없음'): 번짐 그림 + 심 그림, 크기(px), 수명(초), 색. light_art가 비면 없음.
## on_spots = 장면 자리마다 하나씩 (포구 섬광·불화살), 아니면 장면 가운데 하나.
@export var light_art: Texture2D
@export var light_core_art: Texture2D
@export var light_size: Vector2 = Vector2(260, 260)
@export var light_time: float = 0.35
@export var light_color: Color = Color(1.0, 0.95, 0.85, 0.8)
@export var light_on_spots: bool = false
@export var light_offset: Vector2 = Vector2.ZERO

@export_group("시험")
## 시험 스위치 '아군 효과' 지금: 이 장면이 예전에 쓰던 순간 겹 (같은 판의 공용 moment_ink·paper·rain 등).
@export var legacy: SetPieceMomentData


## 쓸 순간 겹: '아군 효과'가 꺼졌으면 예전 것.
static func pick(m: SetPieceMomentData) -> SetPieceMomentData:
	if m and m.legacy and not AllyFxData.get_default().on:
		return m.legacy
	return m


## 친 뒤 이 겹들이 끝나기까지(초).
func after_time() -> float:
	return maxf(maxf(maxf(vignette_fade, wave_time), splat_spread_time + splat_life), light_time)
