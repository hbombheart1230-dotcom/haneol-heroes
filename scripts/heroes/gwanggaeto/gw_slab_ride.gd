class_name GwSlabRide
extends RefCounted
## 통째로 들린 땅(GwLiftSlab) 위의 몸을 그만큼 올려 그린다: 땅만 올라가면 발이 어긋나 떠 보인다 (메인 12-29). 그림만, 자리와 판정은 땅 그대로.
## 발밑 그림자와 체력줄도 땅과 함께, 뇌진격이 이미 띄운 몸은 제 높이가 땅보다 낮을 때만. 찍힌 옥새도 땅에 붙어 함께 오르내리고,
## 뇌진격의 금은 들린 땅의 앞턱에서 끊긴다 (흙 단면 위로 금이 지나갔다). 영웅은 제자리: 발밑의 예고를 피하는 자리가 어긋나면 안 된다.

const RAISED := &"slab_raised"
const FIND := 0.15  ## 뇌진격의 금은 땅이 들리는 틀 앞뒤로 생긴다: 이동안 찾는다 (초)

var ctx: SkillContext
var plan: GwLiftSlab
var center := Vector2.ZERO
var _on: Array[Enemy] = []
var _seal: ConquerorSealFx
var _cracks: Array[QuakeEarthFx] = []
var _t := 0.0


func _init(p_ctx: SkillContext, p_plan: GwLiftSlab, p_center: Vector2) -> void:
	ctx = p_ctx
	plan = p_plan
	center = p_center
	if ctx.player == null:
		return
	_seal = ConquerorSealFx.find(ctx, center)


## 그 적이 딛고 선 땅이 들린 높이 (그림자, 체력줄).
static func surface(e: Enemy) -> float:
	return e.get_meta(RAISED) if e.has_meta(RAISED) else 0.0



## 몸을 더 올릴 높이 (EnemySprite가 묻는다): 스스로 뜬 만큼은 뺀다.
static func raised(e: Enemy) -> float:
	return maxf(surface(e) - AirLook.height(e), 0.0) if e.has_meta(RAISED) else 0.0


func tick(t: float) -> void:
	_t = t
	if t < FIND:
		_find_cracks()
	var now: Array[Enemy] = []
	if t < BrokenGround.DOWN_AT:
		for e in ctx.enemies_in_radius(center, plan.reach):
			var at := e.global_position - center
			if not e.health.is_alive() or FixedGiant.sink(e) > 0.0 or not Geometry2D.is_point_in_polygon(at, plan.shape):
				continue
			var px := plan.height(at, t)
			if px > 0.0:
				e.set_meta(RAISED, px)
				now.append(e)
				e.queue_redraw()
	for e: Variant in _on:
		if is_instance_valid(e) and not now.has(e):
			_down(e)
	_on = now
	if is_instance_valid(_seal):
		_seal.global_position = center - Vector2(0.0, plan.height(Vector2.ZERO, t))


func _find_cracks() -> void:
	if ctx.player == null:
		return
	for n in (ctx.world if ctx.world else ctx.player.get_parent()).get_children():
		var q := n as QuakeEarthFx
		if q and not _cracks.has(q) and q.global_position.distance_to(center) < plan.reach * 2.0:
			_cracks.append(q)
			q.cut = _over_the_cut.bind(q)


func end() -> void:
	tick(INF)
	for q: Variant in _cracks:
		if is_instance_valid(q):
			q.cut = Callable()


## 금의 이 자리(금 그림에서의 px)가 들린 땅의 앞턱 밖, 흙 단면이나 비워진 자리 위인가.
func _over_the_cut(at: Vector2, quake: QuakeEarthFx) -> bool:
	var p := quake.global_position + at - center
	var h := plan.height(p, _t) if _t < BrokenGround.DOWN_AT else 0.0
	return h > 1.0 and Geometry2D.is_point_in_polygon(p, plan.shape) and not Geometry2D.is_point_in_polygon(p + Vector2(0.0, h), plan.shape)


## 내려놓는다. 쓰러진 몸은 자세를 더 안 고르니 뜬 채 굳지 않게 여기서.
func _down(e: Enemy) -> void:
	if e.sprite and not e.health.is_alive():
		e.sprite.position.y += raised(e)
	e.remove_meta(RAISED)
	e.queue_redraw()
