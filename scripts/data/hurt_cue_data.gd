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
## 막 아래 층의 필살 범위·답 표식(HurtCue.LIT)이 보이는 동안: 그것을 읽어야 하므로 아주 옅게.
@export var lit_mult: float = 0.25
## 그대로 머무는 시간 → 걷히는 시간 (실제 초).
@export var hold: float = 0.12
@export var hold_big: float = 0.20
@export var fade: float = 0.14
## 이어 맞기: 앞 맞음에서 이만큼(실제 초) 안에 또 맞으면 다시 어두워지지 않고 옅은 어두움이 이어진다 (깜빡임 방지, 획·진동·소리는 난다).
## 맞은 뒤 무적이 0.40~0.6초라 (HurtResponse.invuln_for) 1초에 두 번 맞는 간격이 다 들어오게 그보다 길다.
@export var gap: float = 0.65
## 이어 맞는 동안의 옅은 어두움 (0~1, veil 진하기의 몫)과 거기까지 스미는 시간.
@export var chain_level: float = 0.4
@export var chain_in: float = 0.1
## 내 접점 섬광(HitImpactLayer, 막보다 위 층)을 이만큼 옅게.
@export var flash_dim: float = 0.75
## 층: 내 기술 그림(5~11) 위, 날아오는 탄(18)·예고(21·22) 아래. 영웅·발밑 체력 띠는 막 위, 획은 막 바로 위이자 영웅 뒤 (몸을 안 가림).
@export var veil_z: int = 16
@export var hero_z: int = 17
@export var stroke_z: int = 16

@export_group("몸: 때린 쪽에서 영웅을 스치는 휜 획")
@export var stroke_color: Color = Color(0.98, 0.95, 0.87, 1.0)
## 붓 그림 (오른쪽이 굵은 머리, 왼쪽이 갈라진 털): 머리가 때린 쪽, 갈라진 끝이 지나간 쪽.
@export var stroke_tex: Texture2D
## 작은 맞음 크기 (px): 때린 쪽 길이 · 지나간 쪽 길이 · 휘어 비켜 가는 폭 · 굵기. 큰 맞음은 big_scale 배.
@export var stroke_near: float = 150.0
@export var stroke_past: float = 140.0
@export var stroke_bow: float = 80.0
@export var stroke_thick: float = 80.0
@export var big_scale: float = 1.3
## 몸 가운데 (발에서 위로 px).
@export var body_up: float = 46.0
## 스쳐 나가는 시간 · 꼬리가 따라 사라지기 시작하는 때 · 다 사라지는 때 (실제 초).
@export var stroke_in: float = 0.05
@export var stroke_tail: float = 0.05
@export var stroke_end: float = 0.12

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


## 이어 맞는 동안의 옅은 어두움 (0~1): since = 이어 맞기가 시작된 뒤, last = 마지막 맞음 뒤 (실제 초).
func chain_at(since: float, last: float) -> float:
	if since < 0.0 or last < 0.0:
		return 0.0
	return chain_level * clampf(since / maxf(chain_in, 0.001), 0.0, 1.0) * clampf(1.0 - (last - gap) / maxf(fade, 0.001), 0.0, 1.0)


## 획에서 보이는 구간 (0 = 때린 쪽 머리, 1 = 갈라진 끝): x부터 y까지. 비었으면 (0, 0).
func stroke_at(t: float) -> Vector2:
	if t < 0.0 or t >= stroke_end:
		return Vector2.ZERO
	return Vector2(clampf((t - stroke_tail) / maxf(stroke_end - stroke_tail, 0.001), 0.0, 1.0),
		clampf(t / maxf(stroke_in, 0.001), 0.4, 1.0))


## 획의 등뼈 (몸 가운데 기준, i = 0..n): from 쪽에서 들어와 몸을 비켜 휘어 반대쪽으로 빠진다. 늘 머리 위쪽으로 휜다 (발밑 체력 띠를 안 지나감).
func stroke_points(from: Vector2, big: bool, n: int) -> PackedVector2Array:
	var d := from.normalized()
	var side := d.orthogonal()
	if side.y > 0.0:
		side = -side
	var k := big_scale if big else 1.0
	var out := PackedVector2Array()
	for i in n + 1:
		var s := float(i) / n
		var bow := 1.0 - (2.0 * s - 1.0) * (2.0 * s - 1.0)
		out.append((d * lerpf(stroke_near, -stroke_past, s) + side * stroke_bow * bow) * k)
	return out
