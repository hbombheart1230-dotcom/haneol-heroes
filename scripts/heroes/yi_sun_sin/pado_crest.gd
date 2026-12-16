class_name PadoCrest
extends Node2D
## 파도격 밀려가는 물마루 (연구 12-17 '가', 통합 아님): 물결 띠가 한 번에 깔리는 대신 앞머리 물마루가 a→b로 밀려가고,
## 띠가 그 뒤를 따라 그려진다 (strip_reveal과 같은 시간). 끝에서 부서지며 사라진다 (물기둥이 그 자리에서 솟음).
## 그림: 말리는 물마루 (+x = 나아가는 쪽), 먹 셰이더 (ink_vfx). 판정 없음 — 그림만.

const INK_SHADER := preload("res://shaders/ink_vfx.gdshader")

var tex: Texture2D
var a := Vector2.ZERO
var b := Vector2.ZERO
## 물마루 높이(px, 물길 폭 방향)·나가는 시간·부서지며 사라지는 시간.
var size := 120.0
var time := 0.24
var fade := 0.12
var _t := 0.0


## 물길 a→b를 따라 물마루 하나를 띄운다. 반환: 만든 노드 (시험).
static func spawn(ctx: SkillContext, p_tex: Texture2D, p_a: Vector2, p_b: Vector2, p_size: float, p_time: float,
		p_fade: float) -> PadoCrest:
	if ctx == null or ctx.player == null or p_tex == null or p_time <= 0.0:
		return null
	var world: Node = ctx.world if ctx.world else ctx.player.get_parent()
	if world == null:
		return null
	var c := PadoCrest.new()
	c.tex = p_tex
	c.a = p_a
	c.b = p_b
	c.size = p_size
	c.time = p_time
	c.fade = p_fade
	world.add_child(c)
	var f := Feedback.instance
	c.z_as_relative = false
	c.z_index = f.feel.skill_art_z if f and f.feel else 0
	var foes := world.get_node_or_null("EnemySpawner")
	if foes:  # 적 밑 (기술 그림 층과 같게: 적을 가리지 않음)
		world.move_child(c, foes.get_index())
	c._place()
	return c


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = INK_SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("roughness", 0.3)
	m.set_shader_parameter("edge_ink", 0.35)
	material = m


func _process(delta: float) -> void:
	_t += delta
	if _t >= time + fade:
		queue_free()
		return
	_place()
	queue_redraw()


## 0~1 나아감 (처음 빠르고 끝에서 무거워짐).
func progress() -> float:
	return 1.0 - pow(1.0 - clampf(_t / maxf(time, 0.001), 0.0, 1.0), 2.0)


func _place() -> void:
	global_position = a.lerp(b, progress())
	rotation = (b - a).angle()


func _draw() -> void:
	if tex == null:
		return
	var k := clampf((_t - time) / maxf(fade, 0.001), 0.0, 1.0)  # 부서짐: 커지며 흐려짐
	var h := size * (1.0 + 0.35 * k)
	var w := h * float(tex.get_width()) / float(tex.get_height())
	draw_texture_rect(tex, Rect2(Vector2(-w * 0.8, -h * 0.5), Vector2(w, h)), false, Color(1, 1, 1, 1.0 - k))
