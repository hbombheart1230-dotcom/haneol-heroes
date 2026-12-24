class_name SaPileGlow
extends Node2D
## 사임당 벌레 갈래의 문턱 빛 (28): "지금 매화를 치면 큰 나비로 터진다"는 신호. 쌓임이 문턱을 넘은 적에 붙은 벌레의 가장자리만
## 천천히 숨 쉬듯 빛난다 (고리 없음). CritterPile.on_stack이 쌓임을 알려 줄 때만 살고, 소식이 끊기거나 문턱 아래면 스르르 꺼진다.
## 그림만. 벌레 모두를 재질 하나로 그린다.

const RIM := preload("res://shaders/sa_pile_rim.gdshader")
const NAME := &"SaPileGlow"
const GROW := 1.24     ## 셰이더 grow와 같게
const KEEP := 0.3      ## 마지막 소식 뒤 켜 두는 초 (CritterPile.STACK_EVERY보다 길게)
const FADE := 0.18
const ALPHA := Vector2(0.55, 0.95)  ## 숨 쉬는 진하기

var target: Enemy
var level := 0.0
var _keep := 0.0
var _t := 0.0


## 쌓임 소식 (CritterPile.on_stack): n = en에 붙은 벌레 수.
static func on_stack(en: Enemy, n: int) -> void:
	var r := CritterPile.rule()
	var f := Feedback.instance
	if r == null or f == null or f.fx == null or not f.fx.is_inside_tree():
		return
	var g := f.fx.get_node_or_null(NodePath(NAME)) as SaPileGlow
	if n < r.pile_need or en == null:
		if g:
			g._keep = 0.0
		return
	if g == null:
		g = SaPileGlow.new()
		g.name = NAME
		f.fx.add_child(g)
	g.target = en
	g._keep = KEEP


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = RIM
	m.set_shader_parameter("grow", GROW)
	material = m
	visible = false


func _process(delta: float) -> void:
	_t += delta
	_keep = maxf(_keep - delta, 0.0)
	var on := _keep > 0.0 and is_instance_valid(target)
	level = move_toward(level, 1.0 if on else 0.0, delta / FADE)
	visible = level > 0.0 and is_instance_valid(target)
	if visible:
		queue_redraw()


func _draw() -> void:
	var f := Feedback.instance
	if f == null or f.player == null or not is_instance_valid(target):
		return
	var c := Color(1, 1, 1, level * lerpf(ALPHA.x, ALPHA.y, 0.5 + 0.5 * sin(_t * 7.0)))
	for b in CritterPile.on_body(get_tree(), f.player, target):
		if b.art == null:
			continue
		var w := b.art_size * GROW
		var h := w * b.art.get_height() / maxf(b.art.get_width(), 1.0)
		draw_set_transform(to_local(b.global_position), 0.0, b.pose())
		draw_texture_rect(b.art, Rect2(-w * 0.5, -h * 0.5, w, h), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
