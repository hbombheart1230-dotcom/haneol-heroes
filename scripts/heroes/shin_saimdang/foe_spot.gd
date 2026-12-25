class_name FoeSpot
extends RefCounted
## 몰아치기 변형이 노리는 적 하나와 맞는 자리 (32): 영웅에게서 SEEK 안의 가장 센 적을 고르고, 닿기 LOCK초 전에 자리를 못박는다 (그 뒤로 비키면 안 맞는다).
## 그림은 at을 따라가면 된다: 못박힌 동안은 그대로 서고, 아니면 적을 따라간다 (기술을 낸 자리에서 SEEK 안까지만).

const SEEK := 340.0
const LOCK := 0.1

var home := Vector2.ZERO
var half := 40.0       ## 맞는 반경 (적 몸 + 여유)
var at: Vector2:
	get:
		var f := foe()
		if _locks <= 0 and f:
			_held = InkForms.leash(home, f.global_position)
		return _held
var _ref: WeakRef
var _held := Vector2.ZERO
var _locks := 0


## center에서 r 안의 가장 센 적 (없으면 null).
static func pick(ctx: SkillContext, center: Vector2, r: float, p_margin: float) -> FoeSpot:
	var p_home := ctx.player.global_position
	var near: Array[Enemy] = []
	for e in ctx.enemies_in_radius(center, r):
		if e.global_position.distance_to(p_home) <= SEEK:
			near.append(e)
	var f := StrongestFoe.of(near)
	if f == null:
		return null
	var s := FoeSpot.new()
	s.home = p_home
	s.half = f.body_radius * f.size_mult + p_margin
	s._ref = weakref(f)
	s._held = f.global_position
	return s


func foe() -> Enemy:
	return _ref.get_ref() as Enemy


## 지금부터 when초 뒤에 친다: 그 LOCK초 전에 자리를 못박고, 치고 나서 푼다.
func strike(ctx: SkillContext, when: float, dmg: int, beside: float, last: bool) -> void:
	var host := ctx.player.get_parent()
	TickDelay.after(host, when - LOCK, func() -> void:
		if at.is_finite():  # 읽는 순간의 자리가 남는다
			_locks += 1)
	TickDelay.after(host, when, func() -> void:
		_hit(ctx, dmg, beside, last)
		_locks -= 1)


## 못박은 자리에 있는 적만 맞는다. 반환: 맞힌 수 (시험).
func _hit(ctx: SkillContext, dmg: int, beside: float, last: bool) -> int:
	if not is_instance_valid(ctx.player):
		return 0
	var f := foe()
	var n := 0
	for en in ctx.enemies_in_radius(at, half):
		if not en.health.is_alive():
			continue
		n += 1
		if en == f:
			if last:
				ctx.hit(en, dmg, true)
			else:
				ctx.tick_hit(en, dmg)
		elif beside > 0.0:
			ctx.tick_hit(en, maxi(roundi(dmg * beside), 1))
	return n
