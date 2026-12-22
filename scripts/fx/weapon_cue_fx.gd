class_name WeaponCueFx
extends Node2D
## '지금 받아쳐라' 신호 한 획 (12-23 사용자 규칙 '고리는 맞는 것이 고리일 때만'): 고리 둘 대신, 무기 끝(와키는 부채)에서 짧게 번쩍이는
## 흰 붓 빛살. 무기를 따라다닌다. 어느 바닥에서도 보이게 먹 테를 한 겹 두른다. 겉모습만 (창 길이·반격 단추 그대로).

## 다 뻗는 데 걸리는 몫 (나머지는 가늘어지며 사라짐).
const OPEN := 0.22
const TILT := -0.6

var _e: Enemy
var _bone := ""
var _tip := Vector3.ZERO
var _len := 160.0
var _w := 26.0
var _dur := 0.25
var _color := Color.WHITE
var _tex: Texture2D
var _t := 0.0


## 이 적이 고리 없는 신호를 쓰면 무기 끝에 번쩍이고 true (3D 리그·무기 끝이 없으면 false = 예전 고리).
static func play(e: Enemy, parent: Node, d: BossCounterData) -> bool:
	if e == null or e.data == null or parent == null or not d.weapon_cue.has(String(e.data.id)):
		return false
	var b := BladeTrailFx.load_data()
	if b == null or not b.enemies.has(String(e.data.id)):
		return false
	var c: Dictionary = b.enemies[String(e.data.id)]
	c = c.get("cue", c)
	var fx := WeaponCueFx.new()
	fx._e = e
	fx._bone = String(c.get("bone", "RightHand"))
	fx._tip = c.get("tip", Vector3.ZERO)
	var at: Variant = EnemyBladeTrail.point(e, fx._bone, fx._tip)
	if at == null:
		fx.free()
		return false
	var br := e.body_radius * EnemySprite.look(e)
	fx._len = br * d.weapon_cue_len
	fx._w = br * d.weapon_cue_width
	fx._dur = d.cue_time
	fx._color = d.cue_color
	fx._tex = b.tex
	fx.z_index = 6
	fx.rotation = TILT
	parent.add_child(fx)
	fx.global_position = at
	return true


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


func _draw() -> void:
	var s := shape(_t / maxf(_dur, 0.001))
	if s.x <= 0.0 or s.y <= 0.0 or _tex == null:
		return
	_streak(_len * s.x * 1.08, _w * s.y * 1.55, Color(0.05, 0.05, 0.07, 0.75 * _color.a))
	_streak(_len * s.x, _w * s.y, _color)


## 양끝이 날카로운 붓 획 (가운데 = 무기 끝).
func _streak(length: float, width: float, c: Color) -> void:
	var b := BrushStrip.new()
	for i in 9:
		var u := i / 8.0
		var w := width * 0.5 * sin(PI * u)
		var x := (u - 0.5) * length
		b.pair(Vector2(x, -w), Vector2(x, w), u, c, c)
	b.flush(self, _tex)
