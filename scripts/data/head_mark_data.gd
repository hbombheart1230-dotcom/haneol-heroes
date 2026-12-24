class_name HeadMarkData
extends Resource
## 머리 위 작은 표식 (HeadMark, 사용자 12-24 "방패 표시 머리 위에 뜨잖아. 그런 식으로 작게 표시해, 색 바꿔서"): 색과 그림만.
## 크기·자리·나타남은 막힘 방패(GuardIconData)와 같은 값. 빨강은 예고만, 보라는 사임당만.

const PATH := "res://data/feel/head_mark.tres"

## 피해를 더 받음: 막힘 방패 그림이 금 가 갈라진 꼴, 금빛 ("지금 치면 더 아프다").
@export var hurt_color: Color = Color(1.0, 0.78, 0.3)
## 갈라진 두 쪽이 벌어진 몫 (그림 폭의).
@export var hurt_gap: float = 0.075
## 순신 칼자국: 쪽빛 짧은 획, 다 차기 바로 앞이면 밝은 색으로 숨 쉰다. 획 길이·굵기·사이 (방패 크기의 몫).
@export var cut_tex: Texture2D
@export var cut_color: Color = Color(0.3, 0.52, 0.9)
@export var cut_ready: Color = Color(0.72, 0.93, 1.0)
@export var cut_size: Vector2 = Vector2(0.82, 0.24)
@export var cut_gap: float = 0.25
## 사임당 벌레가 찼다: 보라 나비 (날갯짓).
@export var bug_tex: Texture2D
## 협공 짝: 마주 기댄 금빛 두 획.
@export var pair_tex: Texture2D
@export var pair_color: Color = Color(1.0, 0.82, 0.36)
## 손가락으로 찍어 고른 적 (TapTarget): 아래로 모이는 흰 두 획.
@export var pick_color: Color = Color(1.0, 0.98, 0.9)
@export var ink: Color = Color(0.05, 0.045, 0.06, 0.95)
## 젖음 · 느려짐: 자리만 (그림이 없으면 뜨지 않는다 — 사용자가 고른 뒤).
@export var wet_tex: Texture2D
@export var slow_tex: Texture2D
## 처음 뜰 때 이만큼 커졌다 제 크기로 (실제 초), 숨 쉬는 표식의 크기 폭과 빠르기.
@export var pop_scale: float = 1.7
@export var pop_time: float = 0.18
@export var beat: float = 0.1
@export var beat_hz: float = 2.2

static var _cached: HeadMarkData


static func get_default() -> HeadMarkData:
	if _cached == null:
		_cached = load(PATH) as HeadMarkData if ResourceLoader.exists(PATH) else HeadMarkData.new()
	return _cached
