class_name HeroHitFlashData
extends Resource
## 영웅 맞음 번쩍 (12-17, 사용자 "영웅들이 맞는게 아직도 잘 안보여"): 3D 영웅 수묵 셰이더(ink_live)에 한지 흰색 → 먹 실루엣 한 박자를 섞는다.
## 이전 번쩍은 곱셈 modulate(1.6)라 어두운 몸을 못 밝혔다. 시험 스위치 '영웅 맞음' (on: true = 새로, false = 지금). 색은 한지 흰색·먹뿐 (빨강·금빛 없음).
## 구운 2D 그림으로 대신 그려지는 영웅은 셰이더가 없어 이전 번쩍·깜빡임 그대로.

const PATH := "res://data/feel/hero_hit_flash.tres"

@export var on: bool = true
## 한지 흰색 몫 시간 → 먹 실루엣 시간 → 풀리는 시간 (실제 초). 합 동안은 무적 깜빡임(알파 낮춤)을 쉰다.
@export var white_time: float = 0.06
@export var ink_time: float = 0.09
@export var fade_time: float = 0.10
## 먹 실루엣 진하기 (0~1).
@export var ink_amount: float = 0.85

static var _cached: HeroHitFlashData


static func get_default() -> HeroHitFlashData:
	if _cached == null:
		_cached = load(PATH) as HeroHitFlashData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HeroHitFlashData.new()
	return _cached


func total() -> float:
	return white_time + ink_time + fade_time
