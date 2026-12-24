class_name HoneyPool
extends SlipField
## 디버프 STICKY 끈끈한 꿀 (묵포공 광폭 29): 떨어진 자리에서 꿀이 둥글게 번진다. 밟은 동안 걸음만 느려지고, 내닫기는 그대로라 한 번이면 건넌다.
## 난이도: 번지는 넓이·남는 시간·느려지는 몫. 필살이 시작되면 걷힘·대장이 쓰러지면 마름은 SlipField와 같은 길.
## 그림: 웅덩이 (honey_pool.gdshader, 잡음 읽기 한 번) + 줄기 (HoneyStrands). 그리기 둘.

const SHADER := preload("res://shaders/honey_pool.gdshader")
const INSIDE := 10.0  ## 보이는 테에서 이만큼 안쪽부터 붙는다
const SHRINK := 130.0  ## 마르며 줄어드는 px (필살이 시작되거나 다 되면)

var reach := 260.0
var form := 0.13  ## 모양 씨앗 0~1 (몇 번째 디버프인가로 정한다: 게임·시뮬 같게)
var _strands: HoneyStrands
var _core := 0.0
var _drops := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _flow_at := -1.0


func settle(_area: PackedVector2Array) -> void:
	reach = (BossDebuffData.at(data.pool_px, boss.difficulty_mode) if is_instance_valid(boss) else data.spread_width) * 0.5
	form = fposmod(0.13 + 0.37 * int(boss.get_meta(BossDebuff.SERIAL, 0)), 1.0) if is_instance_valid(boss) else 0.13
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	var m := data.palette.material(SHADER)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("seed", form)
	material = m
	_strands = HoneyStrands.make(self)


## 이 순간의 가운데 웅덩이 반지름과 혀 다섯 (자리, 반지름): 틱마다 한 번. 그림(honey_pool.gdshader)과 밟는 자리가 같은 값을 읽는다.
func _flow() -> void:
	if _flow_at == _t:
		return
	_flow_at = _t
	var k := 1.0 - clampf(_t / data.spread_time, 0.0, 1.0)
	_core = lerpf(length * 0.4, reach * 0.68, 1.0 - k * k * k)
	for i in 5:
		var h := fposmod(form * 7.13 + i * 0.618, 1.0)
		var late := clampf((_t - 0.10 * i) / (data.spread_time * 1.25), 0.0, 1.0)
		late = 1.0 - (1.0 - late) * (1.0 - late)
		var c := Vector2.from_angle(TAU * (i + 0.85 * h) / 5.0 + form * TAU) * reach * lerpf(0.25, 0.44 + 0.24 * h, late)
		_drops[i] = Vector3(c.x, c.y, reach * (0.17 + 0.25 * fposmod(h * 5.7, 1.0)) * late)


func _shrunk() -> float:
	return SHRINK * pow(1.0 - clampf(left / DRY, 0.0, 1.0), 2.0)


## 테 안쪽으로 몇 px.
func depth(p: Vector2) -> float:
	_flow()
	var best := _core - p.length()
	for d in _drops:
		best = _smax(best, d.z - p.distance_to(Vector2(d.x, d.y)), 30.0)
	return best - _shrunk()


static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


func covers(at: Vector2) -> bool:
	return left > DRY * 0.4 and depth(at - global_position) >= INSIDE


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
		_flow()
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("core", _core)
		m.set_shader_parameter("drop", _drops)
		m.set_shader_parameter("shrink", _shrunk())
		m.set_shader_parameter("pour", _strands.pouring())
		m.set_shader_parameter("foot", to_local(player.global_position) if is_instance_valid(player) and not player.is_dashing() else Vector2(9999, 9999))
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


func _draw() -> void:
	if material == null:
		return
	var h := reach + 60.0
	var quad := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(quad, PackedColorArray([Color.WHITE]), quad)  # 그림을 안 건다: 잡음과 같은 그림을 걸면 읽기 설정이 바뀐다 (PowderSmoke._draw)
