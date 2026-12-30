class_name HurtCueData
extends Resource
## 맞음만 쓰는 신호 (12-25 사용자 "적한테 맞는걸 언제 맞았는지를 잘 모르겠어, 전반적으로"). 예전 맞음 신호(흰 번쩍·짧은 멈춤·흔들림·짧은 진동)는
## 내가 때릴 때와 같은 말이라 묻혔다. 내 공격은 절대 안 하는 것만 쓴다: 세상이 어두워짐 · 두 박자 진동 (+ 둔한 두 박자 소리, 소리 묶음의 hurt).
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
## 이어 맞기: 앞 맞음에서 이만큼(실제 초) 안에 또 맞으면 다시 어두워지지 않고 옅은 어두움이 이어진다 (깜빡임 방지, 진동·소리는 난다).
## 맞은 뒤 무적(0.40~0.6초)에 맞는 멈춤이 더해져 가장 잦아도 0.5초쯤마다 맞는다: 1초에 두 번 가까이 몰아 맞을 때만 걸린다.
## 때린 쪽 붓 획은 뺐다 (12-25: 곧은 것은 막대, 휜 것은 깃털로 보였고 내 기술 그림과 섞임).
@export var gap: float = 0.65
## 이어 맞는 동안의 옅은 어두움 (0~1, veil 진하기의 몫)과 거기까지 스미는 시간.
@export var chain_level: float = 0.6
@export var chain_in: float = 0.1
## 내 접점 섬광(HitImpactLayer, 막보다 위 층)을 이만큼 옅게.
@export var flash_dim: float = 0.75
## 층: 내 기술 그림(5~11) 위, 날아오는 탄(18)·예고(21·22) 아래. 영웅·발밑 체력 띠는 막 위.
@export var veil_z: int = 16
@export var hero_z: int = 17
## 때린 공격의 그림을 막 위(영웅과 같은 층, 영웅 몸 아래)에 두는 가장 긴 시간 (실제 초, 큰 맞음의 막이 다 걷힐 때까지). 이어 맞는 옅은 어두움까지 따라가지 않는다 (StrikeLift).
@export var art_up: float = 0.34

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
