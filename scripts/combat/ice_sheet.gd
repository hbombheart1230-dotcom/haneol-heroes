class_name IceSheet
extends SlipField
## 언 바닥 (BossDebuffData.round_floor, 이만주 광폭 "땅 얼리기" 27): 내려찍은 자리에서 둥글게 번진다. 밖으로 나가면 끝 —
## 걸으면 밀려가고 내닫기는 그대로 듣는다. 판정·미끄러짐·필살이 시작되면 걷힘은 SlipField와 같은 길.
## 그림은 셰이더 하나 (ice_sheet.gdshader): 꼭짓점은 처음 한 번, 틀마다 값 둘만.

const SHADER := preload("res://shaders/ice_sheet.gdshader")
const GROW_TIME := 0.42
## 보이는 모난 가장자리보다 미끄러지는 자리가 이만큼 안쪽 (px): 끝에 걸친 발은 안 미끄러진다.
const INSIDE := 22.0

var reach := 340.0


func settle(_area: PackedVector2Array) -> void:
	reach = data.spread_width * 0.5
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	var m := data.palette.material(SHADER)
	m.set_shader_parameter("hit", length)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("grow", GROW_TIME)
	material = m
	IceSpikes.burst(get_parent(), global_position, length)


## 지금까지 번진 반지름 (그림과 같은 셈).
func radius_now() -> float:
	return lerpf(length * 0.5, reach, 1.0 - pow(1.0 - clampf(_t / GROW_TIME, 0.0, 1.0), 3.0)) - INSIDE


func covers(at: Vector2) -> bool:
	return at.distance_to(global_position) <= radius_now()


func _look() -> void:
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


func _draw() -> void:
	if material == null:
		return
	var h := reach + 70.0
	var quad := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(quad, PackedColorArray([Color.WHITE]), quad, InkNoise.texture())
