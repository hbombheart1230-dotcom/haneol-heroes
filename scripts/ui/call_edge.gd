class_name CallEdge
extends Control
## 대형 부르기 신호 (BossCalls): 대형이 들어오는 쪽 화면 가장자리에 붉은 인주가 번졌다 빠진다 (적 위험 표시라 붉은색).
## HUD 아래 하나를 처음 부를 때 만든다. 여러 묶음이면 가장자리마다 따로 (위·아래 둘 다 번질 수 있다). 실제 시간으로 줄어든다.

## 번지는 시간(초), 그동안 깜박이는 횟수, 가장 진할 때 알파, 화면 짧은 변 대비 깊이, 색.
@export var time: float = 1.4
@export var pulses: int = 2
@export var alpha: float = 0.6
@export var depth: float = 0.2
@export var color: Color = Ink.SEAL

## 가장자리(0 위, 1 아래, 2 왼쪽, 3 오른쪽)마다 남은 시간.
var _left := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


## 부르는 쪽 가장자리를 번지게: dir은 영웅에서 대형 가운데로 (월드 = 화면 방향, 카메라는 돌지 않는다).
static func flash(sp: EnemySpawner, dir: Vector2) -> void:
	var hud := sp.get_parent().get_node_or_null("HUD") if sp and sp.get_parent() else null
	if hud == null:
		return
	var e := hud.get_node_or_null("CallEdge") as CallEdge
	if e == null:
		e = CallEdge.new()
		e.name = "CallEdge"
		e.set_anchors_preset(Control.PRESET_FULL_RECT)
		hud.add_child(e)
		var under := hud.get_node_or_null("HurtVignette")
		if under:  # 다른 가장자리 물듦과 같은 자리 = 글 아래: 싸움 중에 처음 만들어 맨 위에 붙으면 영웅 대사의 끝 글자를 덮었다 (12-28)
			hud.move_child(e, under.get_index() + 1)
	e.show_side(side_of(dir))


static func side_of(dir: Vector2) -> int:
	if absf(dir.y) >= absf(dir.x):
		return 0 if dir.y < 0.0 else 1
	return 2 if dir.x < 0.0 else 3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE


func show_side(side: int) -> void:
	_left[side] = time
	queue_redraw()


## 그 가장자리의 지금 진하기 (0 → alpha → 0을 pulses번).
func strength(side: int) -> float:
	if _left[side] <= 0.0 or time <= 0.0:
		return 0.0
	var k := 1.0 - _left[side] / time
	return alpha * (0.5 - 0.5 * cos(TAU * pulses * k)) * (1.0 - k * 0.3)


func step(real_delta: float) -> void:
	var busy := false
	for i in 4:
		if _left[i] > 0.0:
			_left[i] = maxf(_left[i] - real_delta, 0.0)
			busy = true
	if busy:
		queue_redraw()  # 0이 된 장도 한 번 더 그려 지운다


func _process(delta: float) -> void:
	step(delta / maxf(Engine.time_scale, 0.001))


func _draw() -> void:
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var d := minf(vp.x, vp.y) * depth
	for i in 4:
		var a := strength(i)
		if a <= 0.0:
			continue
		var o := Color(color, a)
		var n := Color(color, 0.0)
		var q: PackedVector2Array
		match i:
			0: q = PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), Vector2(vp.x, d), Vector2(0, d)])
			1: q = PackedVector2Array([Vector2(0, vp.y), vp, Vector2(vp.x, vp.y - d), Vector2(0, vp.y - d)])
			2: q = PackedVector2Array([Vector2.ZERO, Vector2(0, vp.y), Vector2(d, vp.y), Vector2(d, 0)])
			_: q = PackedVector2Array([Vector2(vp.x, 0), vp, Vector2(vp.x - d, vp.y), Vector2(vp.x - d, 0)])
		draw_polygon(q, PackedColorArray([o, o, n, n]))
