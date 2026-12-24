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
## 남긴 영웅 (그 영웅의 파도격만 이 길을 따라 친다, 검토 12-08).
var by: Node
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
	w.by = ctx.player
	ctx.add_to_world(w, Vector2.ZERO)
	return w


## 이 영웅이 남긴 물길마다 그 길 위 적을 친다 (파도격이 부름). 길이 겹쳐도 한 적은 한 번. 반환: 맞힌 수.
static func strike_all(ctx: SkillContext, damage: int, flash_tex: Texture2D, flash_w_k: float = 1.0) -> int:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree() or damage <= 0:
		return 0
	var hits := 0
	var done := {}
	for n in ctx.player.get_tree().get_nodes_in_group(GROUP):
		var w := n as YiWaterPath
		if w == null or w.is_queued_for_deletion() or w.by != ctx.player:
			continue
		for en in ctx.enemies_near_segment(w.a, w.b, w.width * 0.5):
			if done.has(en.get_instance_id()):
				continue
			done[en.get_instance_id()] = true
			if ctx.hit(en, damage, hits == 0):
				hits += 1
		if flash_tex:  # 되짚어 베기 (12-18 '칼질 우선'): 그 길을 띠 한 줄(폭 × flash_w_k)이 다시 벤다
			YiSwingStroke.strip(ctx, flash_tex, w.a, w.b, w.width * flash_w_k, 0.35, 0.08)
		if ctx.fx and ctx.skill:  # 지난 길이 푸른 먹빛 붓 한 줄로 다시 그어진다 (띠 그림은 가는 줄기뿐이라 두 번째 내닫기에서 안 보였다, 12-24; add_slash는 폭×2.4)
			ctx.fx.add_slash(w.a, w.b, w.width / 2.4, 0.45, ctx.skill.fx_color)
	return hits


func _ready() -> void:
	add_to_group(GROUP)
	z_as_relative = false
	StrokeReveal.attach(self)  # 붓 획 그어짐 (12-16 '가'): 물길이 그어지고 끝에 말라 갉아진다


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	StrokeReveal.update(self, _age, life, YiFinisherFrame.get_default().brush_draw if YiSwingStroke.on() else -1.0)  # 사임당식: 0.24초에 그어짐
	queue_redraw()


func _draw() -> void:
	if tex == null:
		return
	var d := b - a
	var k := 1.0 - _age / maxf(life, 0.01)
	draw_set_transform(a, d.angle(), Vector2.ONE)
	draw_texture_rect(tex, Rect2(0.0, -width * 0.5, d.length(), width), false, Color(0.75, 0.92, 1.0, 0.32 * minf(k * 3.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
