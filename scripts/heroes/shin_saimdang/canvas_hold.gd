class_name CanvasHold
extends Node2D
## 화폭 '긴 가둠' (패 v4 변형): 가둔 화폭의 먹 테가 풀릴 때까지 또렷하게 남고, 안의 적은 동작이 멎은 채 먹빛으로 굳어 보인다.
## 그림만 (묶는 시간·피해는 CanvasSkill). 그림은 화폭이 펼칠 때 쓰는 붓 고리 그대로, 적 아래 층 (SkillArtLayer).

const HELD := &"canvas_held"
const FILL := 0.96     ## 고리 그림에서 붓 바깥 끝까지의 몫 (붓 끝 = 가두는 끝)
const COME := 0.2      ## 처음 고리가 옅어지는 사이 짙어지는 초
const DRY := 0.3       ## 풀릴 때 마르는 초
const INK_K := 0.38    ## 굳은 적에 먹빛이 드는 몫

var r := 300.0
var secs := 2.0
var tint := Color(0.55, 0.3, 0.62)
var _held: Array[Enemy] = []
var _ring := {}  ## 화폭이 펼칠 때 같은 끝에 두른 고리의 기록 (FxLayer): 그 고리가 조이면 테도 같이 조인다
var _t := 0.0


static func start(ctx: SkillContext, center: Vector2, p_r: float, trapped: Array[Enemy], p_secs: float, p_tint: Color) -> CanvasHold:
	if ctx == null or not is_instance_valid(ctx.fx) or p_secs <= 0.0:
		return null
	var n := CanvasHold.new()
	n.r = p_r
	n.secs = p_secs
	n.tint = p_tint
	for f: Dictionary in ctx.fx._fx:
		if f["kind"] == "ring" and f["pos"] == center:
			n._ring = f
	for e in trapped:
		e.set_meta(HELD, n.get_instance_id())  # 겹친 화폭이면 나중 것이 맡는다
		n._held.append(e)
	ctx.add_to_world(n, center)
	return n


## 지금 굳어 보이나 (EnemySprite): 가둠이 남았고 정말 묶여 있을 때만 (대장은 먼저 풀린다).
static func stiff(e: Enemy) -> bool:
	return e.has_meta(HELD) and e._stun_left > 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= secs:
		_let_go()
	if _t >= secs + DRY:
		queue_free()
	queue_redraw()


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	for e: Variant in _held:
		if is_instance_valid(e) and (e as Enemy).get_meta(HELD, 0) == get_instance_id():
			(e as Enemy).remove_meta(HELD)
	_held.clear()


func alpha() -> float:
	return clampf(_t / COME, 0.0, 1.0) * clampf((secs + DRY - _t) / DRY, 0.0, 1.0)


## 조이는 박자에 테가 오므라든 크기 (1 = 가두는 끝): 가만히 있으면 밑에서 조이는 고리를 덮어 조임이 안 보인다 (35). 가두는 범위는 그대로.
func squeeze() -> float:
	if not _ring.has("pinch"):
		return 1.0
	return 1.0 - FxLayer.PINCH_K * clampf(1.0 - (float(_ring["t"]) - float(_ring["pinch"])) / maxf(float(_ring["pinch_over"]), 0.01), 0.0, 1.0)


func _draw() -> void:
	var a := alpha()
	var s := Vector2.ONE * r * squeeze() * 2.0 / FILL
	for k in 2:  # 보랏빛 위에 먹 (같은 그림이라 한 묶음)
		draw_set_transform(Vector2.ZERO, 2.4 if k == 0 else 0.0, Vector2.ONE)
		draw_texture_rect(InkPaint.RING, Rect2(-s * 0.5, s), false, Color(tint, 0.9 * a) if k == 0 else Color(Ink.INK, 0.95 * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
