class_name SaPileGlow
extends Node2D
## 사임당 벌레 갈래의 문턱 빛 (28): "지금 매화를 치면 큰 나비로 터진다"는 신호. 쌓임이 문턱을 넘은 적에 붙은 벌레 무리의 바깥 가장자리만
## 천천히 숨 쉬듯 빛난다 (고리 없음). 벌레가 한곳에 겹쳐서, 벌레마다 테를 두르면 통짜 덩어리가 된다 → 무리 뒤에 깔고 벌레를 그 위로 올린다. CritterPile.on_stack이 쌓임을 알려 줄 때만 살고, 소식이 끊기거나 문턱 아래면 스르르 꺼진다.
## 그림만. 벌레 모두를 재질 하나로 그린다.

const RIM := preload("res://shaders/sa_pile_rim.gdshader")
const NAME := &"SaPileGlow"
const GROW := 1.13
const Z := 1           ## 적 몸 위. 빛나는 동안 붙은 벌레는 그 위(Z + 1)
const KEEP := 0.3      ## 마지막 소식 뒤 켜 두는 초 (CritterPile.STACK_EVERY보다 길게)
const FADE := 0.18
const ALPHA := Vector2(0.35, 0.8)  ## 숨 쉬는 진하기

var target: Enemy
var level := 0.0
var _keep := 0.0
var _t := 0.0
var _lifted: Array = []  # 위로 올린 벌레들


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
	material = m
	z_as_relative = false
	z_index = Z
	visible = false


func _process(delta: float) -> void:
	_t += delta
	_keep = maxf(_keep - delta, 0.0)
	var on := _keep > 0.0 and is_instance_valid(target)
	level = move_toward(level, 1.0 if on else 0.0, delta / FADE)
	visible = level > 0.0 and is_instance_valid(target)
	_lift()
	if visible:
		queue_redraw()


## 붙은 벌레를 빛 위로 (꺼지거나 떨어지면 제자리로).
func _lift() -> void:
	var f := Feedback.instance
	var now: Array = CritterPile.on_body(get_tree(), f.player, target) if visible and f and f.player else []
	for b: Variant in _lifted:
		if is_instance_valid(b) and not b in now:
			(b as SummonCritter).z_index = 0
	for b: SummonCritter in now:
		b.z_index = Z + 1
	_lifted = now


func _draw() -> void:
	if not is_instance_valid(target):
		return
	var c := Color(1, 1, 1, level * lerpf(ALPHA.x, ALPHA.y, 0.5 + 0.5 * sin(_t * 7.0)))
	for b: Variant in _lifted:
		if not is_instance_valid(b) or b.art == null:
			continue
		var w: float = b.art_size * GROW
		var h := w * b.art.get_height() / maxf(b.art.get_width(), 1.0)
		draw_set_transform(to_local(b.global_position), 0.0, b.pose())
		draw_texture_rect(b.art, Rect2(-w * 0.5, -h * 0.5, w, h), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
