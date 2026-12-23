class_name DazeFootMark
extends Node2D
## 광개토 혼절 표시 (12-23 메인): 맞은 큰 적(정예·중장·대장) 발치에 있는 쾅 자국 그림(EarthCrackData.slam_tex)이 작게 떠서
## 받는 피해가 늘어난 동안(DamageMark) 따라다니다 사라진다. 졸병에는 달지 않는다 (떼가 많아 어지러움). 새 그림 없음.

var _en: WeakRef
var _tex: Texture2D
var _size := 130.0
var _tint := Color(1, 1, 1, 0.9)
var _life := 2.0
var _t := 0.0


## 큰 적에게만 단다. 달았으면 true. (졸병·표 없음이면 false)
static func attach(ctx: SkillContext, en: Enemy, d: EarthCrackData, secs: float) -> bool:
	if d == null or d.slam_tex == null or ctx == null or en == null or not is_instance_valid(en) or secs <= 0.0:
		return false
	if not CritterSwat.is_boss_tier(en) or not en.is_inside_tree():
		return false
	var n := DazeFootMark.new()
	n._en = weakref(en)
	n._tex = d.slam_tex
	n._tint = Color(d.tint, 0.9)
	n._life = secs
	n.z_as_relative = false
	var f := Feedback.instance
	n.z_index = f.feel.skill_art_z if f and f.feel else 0
	ctx.add_to_world(n, en.global_position)
	return true


func _process(delta: float) -> void:
	_t += delta
	var e := _en.get_ref() as Enemy if _en else null
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead() or _t >= _life:
		queue_free()
		return
	global_position = e.global_position
	queue_redraw()


func _draw() -> void:
	var a := clampf(minf(_t / 0.1, (_life - _t) / 0.4), 0.0, 1.0)
	draw_texture_rect(_tex, Rect2(-Vector2.ONE * _size * 0.5, Vector2.ONE * _size), false, Color(_tint, _tint.a * a))
