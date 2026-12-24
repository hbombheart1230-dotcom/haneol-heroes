class_name HoneyPool
extends SlipField
## 디버프 STICKY 끈끈한 꿀 (묵포공 광폭 29): 떨어진 자리에서 꿀이 둥글게 번진다. 밟은 동안 걸음만 느려지고, 내닫기는 그대로라 한 번이면 건넌다.
## 난이도: 번지는 넓이·남는 시간·느려지는 몫. 필살이 시작되면 걷힘·대장이 쓰러지면 마름은 SlipField와 같은 길.
## 그림: 웅덩이 (honey_pool.gdshader, 잡음 읽기 한 번) + 줄기 (HoneyStrands). 그리기 둘.

const SHADER := preload("res://shaders/honey_pool.gdshader")
const INSIDE := 48.0  ## 굽이치는 가장자리의 가장 들어간 데보다 안쪽부터 붙는다 (안 보이는 데서 느려지지 않게)
const SHRINK := 130.0  ## 마르며 줄어드는 px (honey_pool.gdshader와 같음)

var reach := 260.0
var _strands: HoneyStrands


func settle(_area: PackedVector2Array) -> void:
	reach = (BossDebuffData.at(data.pool_px, boss.difficulty_mode) if is_instance_valid(boss) else data.spread_width) * 0.5
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	var m := data.palette.material(SHADER)
	m.set_shader_parameter("hit", length)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("grow", data.spread_time)
	material = m
	_strands = HoneyStrands.make(self)


func radius_now() -> float:
	return lerpf(length * 0.6, reach, 1.0 - pow(1.0 - clampf(_t / data.spread_time, 0.0, 1.0), 3.0)) - INSIDE - SHRINK * pow(1.0 - clampf(left / DRY, 0.0, 1.0), 2.0)


func covers(at: Vector2) -> bool:
	return left > DRY * 0.4 and at.distance_to(global_position) <= radius_now()


func _touch(_delta: float) -> void:
	if not covers(player.global_position):
		return
	player.slow_for(HOLD, BossDebuffData.at(data.stick_walk, boss.difficulty_mode) if is_instance_valid(boss) else 0.6)
	if not _told and is_instance_valid(boss):
		_told = true
		BossDebuff.say(boss, data, 1.2)


func holds() -> bool:
	return is_instance_valid(player) and covers(player.global_position)


func _look() -> void:
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("pour", _strands.pouring())
		m.set_shader_parameter("foot", to_local(player.global_position) if is_instance_valid(player) and not player.is_dashing() else Vector2(9999, 9999))
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


func _draw() -> void:
	if material == null:
		return
	var h := reach + 60.0
	var quad := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(quad, PackedColorArray([Color.WHITE]), quad, InkNoise.texture())
