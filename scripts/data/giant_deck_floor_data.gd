class_name GiantDeckFloorData
extends Resource
## 고정 거대형의 뱃전 그림을 전장 바닥과 잇는 값 (FixedGiantData.deck_floor, 명량 구루시마): 난간 앞의 배 옆면·물결을 걷고
## 높은 뱃전 그림의 갑판 널을 앞으로 늘여 깔아, 영웅이 설 수 있는 자리의 발밑이 갑판이 되게 한다. 그림만. 비면 그림 그대로.

const SHADER := preload("res://shaders/deck_floor.gdshader")

## 난간 밑줄이 놓이는 높이 (그림 높이의 몫: 왼쪽 끝, 오른쪽 끝). 높은 뱃전 / 낮아진 (기운) 뱃전. 걸을 수 있는 자리의 맨 뒤보다 위라야 한다.
@export var high_cut: Vector2 = Vector2(0.418, 0.418)
@export var low_cut: Vector2 = Vector2(0.36, 0.45)
## 원래 그림에서 난간 밑줄의 높이.
@export var high_art: Vector2 = Vector2(0.448, 0.448)
@export var low_art: Vector2 = Vector2(0.521, 0.638)
## 낮아진 난간의 키 배율과, 낮아지는 동안 높은 난간이 갑판 뒤로 가라앉는 길이 (그림 높이의 몫).
@export var low_squash: float = 0.75
@export var drop: float = 0.18
## 높은 뱃전 그림(deck)에서 갑판 널이 그려진 줄 (난간 쪽, 앞쪽)과 그것을 앞으로 늘이는 길이 (그림 높이의 몫).
@export var plank_rows: Vector2 = Vector2(0.451, 0.597)
@export var reach: float = 0.5
@export var fan: float = 1.6
## 앞쪽 널의 색 배율 (기함 바닥 색에 이어지게)과 다 바뀌는 거리.
@export var front_gain: Vector3 = Vector3.ONE
@export var gain_at: float = 0.42
## 널 그림의 평균 색 (앞쪽 결을 누르는 기준).
@export var plank_mean: Vector3 = Vector3(0.4, 0.4, 0.4)
## 낮아졌을 때 갑판 널이 앞까지 물에 젖어 어두운 정도 (칠 수 있는 때의 신호: 멀리 서서 난간이 화면 위에 걸려도 보인다).
@export var low_wet: float = 0.8
@export var wet_tint: Vector3 = Vector3(0.68, 0.85, 0.94)
## 젖은 널의 앞 끝 (난간 밑줄부터의 거리, 스며드는 폭): 마른 널보다 멀리, 붓 끝이 또렷하게.
@export var low_fade: Vector2 = Vector2(0.4, 0.06)
## 바닥으로 스며드는 앞 끝 (난간 밑줄부터의 거리)과 그 폭, 양옆이 안으로 드는 폭.
@export var fade_at: float = 0.34
@export var fade_px: float = 0.15
@export var side: float = 0.2
## 대장이 쓰러져 몸이 사라지기 시작할 때부터 뱃전이 다 물러나 기함 바닥이 드러나는 초 (BossFall.end 안에 끝나야 한다).
@export var leave_time: float = 1.0


## 뱃전 한 장의 재질. low = 낮아진 뱃전.
func material(planks: Texture2D, low: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("planks", planks)
	m.set_shader_parameter("cut", low_cut if low else high_cut)
	m.set_shader_parameter("art_cut", low_art if low else high_art)
	m.set_shader_parameter("squash", low_squash if low else 1.0)
	m.set_shader_parameter("wood_cut", maxf(high_cut.x, high_cut.y))
	m.set_shader_parameter("rows", plank_rows)
	m.set_shader_parameter("wet", low_wet if low else 0.0)
	for k: String in ["reach", "fan", "front_gain", "plank_mean", "wet_tint", "gain_at", "fade_at", "fade_px", "side"]:
		m.set_shader_parameter(k, get(k))
	if low:
		m.set_shader_parameter("fade_at", low_fade.x)
		m.set_shader_parameter("fade_px", low_fade.y)
	return m


## 뱃전이 물러난 정도 k(0~1)를 재질에: 난간이 먼저 갑판 뒤로 가라앉고(rail_drop = 이미 가라앉은 길이), 널이 앞에서부터 붓결로 걷힌다.
func leave(m: ShaderMaterial, low: bool, k: float, rail_drop: float) -> void:
	var art := low_art if low else high_art
	m.set_shader_parameter("drop", lerpf(rail_drop, maxf(art.x, art.y), smoothstep(0.0, 0.6, k)))
	m.set_shader_parameter("leave", clampf((k - 0.1) / 0.9, 0.0, 1.0))
