class_name HurtCueData
extends Resource
## 맞음만 쓰는 신호 (12-25 사용자 "적한테 맞는걸 언제 맞았는지를 잘 모르겠어, 전반적으로"). 예전 맞음 신호(흰 번쩍·짧은 멈춤·흔들림·짧은 진동)는
## 내가 때릴 때와 같은 말이라 묻혔다. 내 공격은 절대 안 하는 것만 쓴다: 세상이 어두워짐 · 적 쪽에서 오는 획 · 두 박자 진동 (+ 둔한 두 박자 소리, 소리 묶음의 hurt).
## 두 단계: 작은 맞음 / 큰 맞음 (BigMomentData.hurt_big_share부터). 피해·무적·멈춤은 그대로.

const PATH := "res://data/feel/hurt_cue.tres"

@export_group("눈: 세상이 먹빛으로 가라앉음")
@export var veil: Color = Color(0.04, 0.04, 0.06, 0.58)
## 큰 적에 가린 채 맞으면 (HeroOcclusion): 영웅을 못 올리므로 옅게.
@export var covered_mult: float = 0.55
## 그대로 머무는 시간 → 걷히는 시간 (실제 초).
@export var hold: float = 0.12
@export var hold_big: float = 0.20
@export var fade: float = 0.14
## 앞 어두워짐이 시작되고 이만큼(실제 초) 안에 또 맞으면 다시 어두워지지 않는다 (깜빡임 방지, 획·진동은 난다).
@export var gap: float = 0.6
## 내 접점 섬광(HitImpactLayer, 막보다 위 층)을 이만큼 옅게.
@export var flash_dim: float = 0.75
## 층: 내 기술 그림(5~11) 위, 날아오는 탄(18)·예고(21·22) 아래. 영웅·발밑 체력 띠·획은 막 위.
@export var veil_z: int = 16
@export var hero_z: int = 17
@export var stroke_z: int = 19

@export_group("몸: 때린 쪽에서 오는 획")
@export var stroke_color: Color = Color(0.98, 0.95, 0.87, 1.0)
@export var stroke_ink: Color = Color(0.05, 0.04, 0.05, 0.9)
## 작은 맞음 / 큰 맞음: 길이·굵기 (px, 붓 그림 비율 8:1 가까이 — 짧고 굵으면 깔때기로 보인다). 붓끝이 영웅 쪽이고 몸 가장자리 앞에서 멈춘다.
@export var stroke_size: Vector2 = Vector2(150, 22)
@export var stroke_size_big: Vector2 = Vector2(250, 38)
## 몸 가운데(발에서 위로 px)와 획 끝 사이 (몸 반지름 배).
@export var body_up: float = 46.0
@export var stop_short: float = 1.25
## 꽂히는 시간 → 걷히는 시간 (실제 초).
@export var stroke_in: float = 0.05
@export var stroke_out: float = 0.22

@export_group("손: 맞음만 두 박자")
@export var haptic: HapticPattern
@export var haptic_big: HapticPattern
## 맞은 뒤 내 공격 진동이 쉬는 시간 (실제 초, 작은/큰). 예고·필살 같은 알림 진동은 그대로 나간다.
@export var rest: float = 0.24
@export var rest_big: float = 0.36

static var _cached: HurtCueData


static func get_default() -> HurtCueData:
	if _cached == null:
		_cached = load(PATH) as HurtCueData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HurtCueData.new()
	return _cached


## 막 진하기 (0~1): t = 맞은 뒤 실제 초. 바로 어두워지고, 머물다, 걷힌다.
func veil_at(t: float, big: bool) -> float:
	var h := hold_big if big else hold
	if t < 0.0 or t >= h + fade:
		return 0.0
	return 1.0 if t <= h else 1.0 - (t - h) / maxf(fade, 0.001)


## 획: x = 꽂힌 정도(0~1), y = 진하기(0~1).
func stroke_at(t: float) -> Vector2:
	if t < 0.0 or t >= stroke_in + stroke_out:
		return Vector2.ZERO
	var u := clampf((t - stroke_in) / maxf(stroke_out, 0.001), 0.0, 1.0)
	return Vector2(clampf(t / maxf(stroke_in, 0.001), 0.35, 1.0), 1.0 - u * u)
