class_name SteelTrap
extends Node2D
## 쇠덫 하나 (12-24, 필살 답 덫과 '사냥 덫' 기술이 함께 쓴다): 눈밭 + 뒤턱·받침 + 앞턱. 턱의 칸이 바뀔 때만 다시 그려 가만히 있는 덫은 셈이 없다.
## 다물리면 앞턱이 몸 위(z 18)로 올라와 두 턱이 다리 앞뒤를 문다. 눈과 쇳불은 FlowBurstFx 조각 (snap_burst).

const SNOW_BITS := preload("res://data/vfx/flow/trap_snow.tres")
const IRON_BITS := preload("res://data/vfx/flow/trap_sparks.tres")
const OVER_Z := 18

var r := 80.0
var open := 1.0
var _step := -1
var _hot := 0.0
var _snowy := false
var _salt := 0
var _back := Node2D.new()
var _front := Node2D.new()
var _over: Node2D


## snow_r > 0 = 그만한 눈밭에 숨긴다.
static func make(parent: Node, radius: float, snow_r: float = 0.0, salt: int = 0) -> SteelTrap:
	var t := SteelTrap.new()
	t.r = radius
	t._salt = salt
	t._snowy = snow_r > 0.0
	if t._snowy:
		var under := Node2D.new()
		under.name = "Snow"
		under.draw.connect(func() -> void: SnowPatch.under(under, snow_r, salt))
		t.add_child(under)
	t.add_child(t._back)
	t.add_child(t._front)
	t._back.draw.connect(func() -> void: SteelTrapMesh.draw(t._back, SteelTrapMesh.Part.BACK, t.open, t.r, t._snowy))
	t._front.draw.connect(func() -> void: SteelTrapMesh.draw(t._front, SteelTrapMesh.Part.FRONT, t.open, t.r, t._snowy))
	if t._snowy:
		var heap := Node2D.new()
		heap.draw.connect(func() -> void: SnowPatch.over(heap, radius, salt))
		t.add_child(heap)
		t._over = heap
	parent.add_child(t)
	return t


## 벌어진 몫 0~1.
func pose(to: float) -> void:
	open = to
	var s := SteelTrapMesh.step_of(to)
	if s != _step:
		_step = s
		_back.queue_redraw()
		_front.queue_redraw()


## 쇠가 밝아지고 떠는 몫 0~1 (영웅이 곁에 섬), k = 떨림 시각.
func heat(to: float, k: float) -> void:
	if to <= 0.0 and _hot <= 0.0:
		return
	_hot = to
	var c := Color.WHITE.lerp(Color(1.75, 1.8, 1.85), to)
	_back.modulate = c
	_front.modulate = c
	var shake := Vector2(sin(k * 71.0), 0.6 * sin(k * 93.0)) * 2.2 * to
	_back.position = shake
	_front.position = shake


## 철컥: 덮었던 눈이 날아가고 쇳불이 튄다. over = 앞턱이 몸 위로.
func snap_burst(way: Vector2, over: bool) -> void:
	shed()
	if over:
		_front.z_as_relative = false
		_front.z_index = OVER_Z
	FlowBurstFx.play(get_parent(), SNOW_BITS, global_position, way if way.length_squared() > 0.01 else Vector2.DOWN, r * 2.2)
	FlowBurstFx.play(get_parent(), IRON_BITS, global_position + Vector2(0, -r * 0.45), Vector2.UP, r * 1.9)


## 덮은 눈을 턴다.
func shed() -> void:
	if _over:
		_over.queue_free()
		_over = null


## 눈밭에서 뽑힌다 (물린 다리를 따라간다): 눈밭은 제자리에 남는다. 옮기기 전에 부른다.
func pull_out() -> void:
	var snow := get_node_or_null("Snow")
	if snow:
		snow.reparent(get_parent())
		get_parent().move_child(snow, 0)


## 순수: 다물리기 시작한 뒤 t초의 벌어진 몫 (콱 닫히고 조금 튀었다 멎는다).
static func snap(t: float) -> float:
	if t <= 0.0:
		return 1.0
	return maxf(1.0 - t / 0.05, 0.0) if t < 0.05 else 0.16 * exp(-(t - 0.05) * 16.0) * absf(sin((t - 0.05) * 40.0))
