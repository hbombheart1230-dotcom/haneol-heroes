class_name WeaponCueFx
extends Node2D
## '지금 받아쳐라' 신호 한 획 (12-23 사용자 규칙 '고리는 맞는 것이 고리일 때만'): 고리 둘 대신, 무기 끝(부채·칼·낫·앞발)에서 짧게 번쩍이는
## 흰 붓 빛살. 무기를 따라다닌다. 어느 바닥에서도 보이게 먹 테를 한 겹 두른다. 겉모습만 (창 길이·반격 단추 그대로).

## 다 뻗는 데 걸리는 몫 (나머지는 가늘어지며 사라짐).
const OPEN := 0.22
const TILT := -0.6
const TEX := preload("res://assets/vfx/ink_streak.png")
## 빛살을 가로지르는 짧은 획 (긴 획 대비): 긴 획만 있으면 손에 든 칼날로 읽혔다 (첫 시안).
const CROSS := 0.42

var _e: Enemy
var _bone := ""
var _tip := Vector3.ZERO
var _len := 160.0
var _w := 26.0
var _dur := 0.25
var _color := Color.WHITE
var _t := 0.0
## 흰 심을 더해 빛나게 그리는 자식 (어두운 전장·밤 빛 아래에서도 잿빛이 안 됨). 먹 테는 이 노드가 먼저 그린다.
var _core: Node2D


## 무기 끝(BossCounterData.cue_points → 칼끝 띠의 끝 → 오른손)에 번쩍인다. 3D 몸이 없으면 영웅 쪽 가슴 옆 (받아칠 때를 못 알리는 일은 없게).
static func play(e: Enemy, parent: Node, d: BossCounterData, toward: Vector2 = Vector2.RIGHT) -> WeaponCueFx:
	if e == null or e.data == null or parent == null:
		return null
	var c := spot(String(e.data.id), d)
	var br := e.body_radius * EnemySprite.look(e)
	var fx := WeaponCueFx.new()
	fx._e = e
	fx._bone = String(c["bone"])
	fx._tip = c["tip"]
	var s := size_of(br, d)
	fx._len = s.x
	fx._w = s.y
	fx._dur = d.cue_time
	fx._color = d.cue_color
	fx.z_index = 6
	fx.rotation = TILT
	fx._core = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx._core.material = add
	fx._core.draw.connect(fx._draw_core)
	fx.add_child(fx._core)
	parent.add_child(fx)
	var at: Variant = EnemyBladeTrail.point(e, fx._bone, fx._tip)
	fx.global_position = at if at != null else e.global_position + toward.normalized() * br * 0.9 + Vector2.UP * br * 0.9
	return fx


## 그 적의 신호 자리 {bone, tip} (순수, 시험용).
static func spot(id: String, d: BossCounterData) -> Dictionary:
	if d.cue_points.has(id):
		return d.cue_points[id]
	var b := BladeTrailFx.load_data()
	var c: Dictionary = b.enemies.get(id, {}) if b else {}
	return {"bone": c.get("bone", "RightHand"), "tip": c.get("tip", Vector3.ZERO)}


## (길이, 굵기) px: 몸에 비례하되 거인에서 너무 커지지 않게 상한 (순수, 시험용).
static func size_of(body: float, d: BossCounterData) -> Vector2:
	var l := clampf(body * d.weapon_cue_len, d.weapon_cue_min, d.weapon_cue_max)
	return Vector2(l, l * d.weapon_cue_width / d.weapon_cue_len)


## 나이 k(0~1) → (길이 몫, 굵기 몫): 확 뻗고 가늘어진다 (순수, 시험용).
static func shape(k: float) -> Vector2:
	var open := 1.0 - pow(1.0 - clampf(k / OPEN, 0.0, 1.0), 3.0)
	return Vector2(open, 1.0 - smoothstep(OPEN, 1.0, k))


func _process(delta: float) -> void:
	_t += delta
	if _t >= _dur:
		queue_free()
		return
	var at: Variant = EnemyBladeTrail.point(_e, _bone, _tip) if is_instance_valid(_e) else null
	if at != null:
		global_position = at
	queue_redraw()
	_core.queue_redraw()


func _draw() -> void:
	_rays(self, 1.06, 1.5, Color(0.05, 0.05, 0.07, 0.45 * _color.a), 1)


func _draw_core() -> void:
	_rays(_core, 1.0, 1.0, _color, 2)


## 긴 획 + 가로 획 (그리기 호출 1). times = 겹쳐 그리는 수 (흰 심을 또렷이).
func _rays(canvas: CanvasItem, len_k: float, width_k: float, c: Color, times: int) -> void:
	var s := shape(_t / maxf(_dur, 0.001))
	if s.x <= 0.0 or s.y <= 0.0:
		return
	var b := BrushStrip.new()
	for turn in [0.0, PI * 0.5]:
		for i in times:
			_streak(b, turn, _len * s.x * (1.0 if turn == 0.0 else CROSS) * len_k, _w * s.y * width_k, c)
	b.flush(canvas, TEX)


## 양끝이 날카로운 붓 획 (가운데 = 무기 끝).
func _streak(b: BrushStrip, turn: float, length: float, width: float, c: Color) -> void:
	b.cut()
	for i in 9:
		var u := i / 8.0
		var w := width * 0.5 * sin(PI * u)
		var x := (u - 0.5) * length
		b.pair(Vector2(x, -w).rotated(turn), Vector2(x, w).rotated(turn), u, c, c)
