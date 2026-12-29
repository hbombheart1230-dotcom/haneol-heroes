class_name GwSlabRide
extends RefCounted
## 통째로 들린 땅(GwLiftSlab) 위의 몸을 그만큼 올려 그린다: 땅만 올라가면 발이 어긋나 떠 보인다 (메인 12-29). 그림만, 자리와 판정은 땅 그대로.
## 뇌진격이 이미 띄운 몸은 제 높이가 땅보다 낮을 때만. 찍힌 옥새도 땅에 붙어 함께 오르내린다.

const RAISED := &"slab_raised"

var ctx: SkillContext
var plan: GwLiftSlab
var center := Vector2.ZERO
var _on: Array[Enemy] = []
var _seal: ConquerorSealFx


func _init(p_ctx: SkillContext, p_plan: GwLiftSlab, p_center: Vector2) -> void:
	ctx = p_ctx
	plan = p_plan
	center = p_center
	_seal = ConquerorSealFx.find(ctx, center) if ctx.player else null


## 그 적이 올라선 높이 (EnemySprite가 묻는다).
static func raised(e: Enemy) -> float:
	return e.get_meta(RAISED) if e.has_meta(RAISED) else 0.0


func tick(t: float) -> void:
	var now: Array[Enemy] = []
	if t < BrokenGround.DOWN_AT:
		for e in ctx.enemies_in_radius(center, plan.reach):
			var at := e.global_position - center
			if not e.health.is_alive() or FixedGiant.sink(e) > 0.0 or not Geometry2D.is_point_in_polygon(at, plan.shape):
				continue
			var px := plan.height(at, t) - AirLook.height(e)
			if px > 0.0:
				e.set_meta(RAISED, px)
				now.append(e)
	for e: Variant in _on:
		if is_instance_valid(e) and not now.has(e):
			_down(e)
	_on = now
	if is_instance_valid(_seal):
		_seal.global_position = center - Vector2(0.0, plan.height(Vector2.ZERO, t))


func end() -> void:
	tick(INF)


## 내려놓는다. 쓰러진 몸은 자세를 더 안 고르니 뜬 채 굳지 않게 여기서.
func _down(e: Enemy) -> void:
	if e.sprite and not e.health.is_alive():
		e.sprite.position.y += raised(e)
	e.remove_meta(RAISED)
