class_name YiWaterPath
extends Node2D
## 순신 물결 갈래 변형 '물길' (카드 개편 4a, 사용자 12-08 '가'): 해일검기가 지나간 자리에 물길이 잠시 남고,
## 파도격을 쓰면 남은 물길마다 그 길을 따라 물이 다시 친다 (strike_all).
## 해일 몸통 구조와 떼어 둔다 (메인 12-08: 해일검기를 해룡참식으로 다시 짤 수 있음) — 남기는 쪽은 시작·끝·폭·시간만 넘긴다.

const GROUP := &"yi_water_path"

var a := Vector2.ZERO
var b := Vector2.ZERO
var width := 100.0
var life := 4.0
var tex: Texture2D
var _age := 0.0


## 물길 하나를 남긴다 (a→b, 판정 폭 width px, life초). 반환: 남긴 물길 (시험).
static func leave(ctx: SkillContext, p_a: Vector2, p_b: Vector2, p_width: float, p_life: float, p_tex: Texture2D) -> YiWaterPath:
	if ctx == null or ctx.player == null or p_life <= 0.0 or p_a.distance_squared_to(p_b) < 1.0:
		return null
	var w := YiWaterPath.new()
	w.a = p_a
	w.b = p_b
	w.width = p_width
	w.life = p_life
	w.tex = p_tex
	ctx.add_to_world(w, Vector2.ZERO)
	return w


## 남은 물길마다 그 길 위 적을 한 번씩 친다 (파도격이 부름). 반환: 맞힌 수.
static func strike_all(ctx: SkillContext, damage: int, flash_tex: Texture2D) -> int:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree() or damage <= 0:
		return 0
	var hits := 0
	for n in ctx.player.get_tree().get_nodes_in_group(GROUP):
		var w := n as YiWaterPath
		if w == null or w.is_queued_for_deletion():
			continue
		for en in ctx.enemies_near_segment(w.a, w.b, w.width * 0.5):
			if ctx.hit(en, damage, hits == 0):
				hits += 1
		if flash_tex:  # 물길을 따라 물이 다시 밀려간다 (붓 띠)
			Feedback.vfx_strip(flash_tex, w.a, w.b, w.width, 0.35, 0.08)
	return hits


func _ready() -> void:
	add_to_group(GROUP)
	z_as_relative = false


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if tex == null:
		return
	var d := b - a
	var k := 1.0 - _age / maxf(life, 0.01)
	draw_set_transform(a, d.angle(), Vector2.ONE)
	draw_texture_rect(tex, Rect2(0.0, -width * 0.5, d.length(), width), false, Color(0.75, 0.92, 1.0, 0.32 * minf(k * 3.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
