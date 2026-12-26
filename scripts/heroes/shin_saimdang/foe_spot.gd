class_name FoeSpot
extends RefCounted
## 몰아치기 변형이 노리는 적 하나와 맞는 자리 (32): 기술을 낸 자리에서 SEEK 안, 화면 안의 가장 센 적을 고르고, 닿기 LOCK초 전에 자리를 못박는다 (그 뒤로 비키면 안 맞는다).
## 그림은 at을 따라가면 된다: 못박힌 동안은 그대로 서고, 아니면 적을 따라간다 (기술을 낸 자리에서 SEEK 안까지만).

const SEEK := 340.0  ## 보통의 끝. 더 멀리 닿는 기술은 pick에 제 끝(SkillDef.reach_end)을 준다
const LOCK := 0.1

var home := Vector2.ZERO
var seek := SEEK
var half := 40.0       ## 맞는 반경 (적 몸 + 여유)
var at: Vector2:
	get:
		var f := foe()  # 읽기만 한다: 그림이 틀마다 읽어도 맞는 자리가 달라지지 않는다
		return home + (f.global_position - home).limit_length(seek) if _locks <= 0 and f else _held
var _ref: WeakRef
var _held := Vector2.ZERO
var _locks := 0


## 영웅이 없거나 쓰러졌나: 남은 타를 내지 않는다.
static func over(ctx: SkillContext) -> bool:
	return not is_instance_valid(ctx.player) or ctx.player.is_dead()


## center에서 r 안의 가장 센 적 (없으면 null). p_home = 끝(p_seek)을 재는 자리: 놓는 기술(화폭)은 놓인 가운데, 나머지는 기술을 낸 때의 영웅 자리.
static func pick(ctx: SkillContext, center: Vector2, r: float, p_margin: float, p_home: Vector2, p_seek: float = SEEK) -> FoeSpot:
	var f := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(center, r), p_home, p_seek))
	if f == null:
		return null
	var s := FoeSpot.new()
	s.home = p_home
	s.seek = p_seek
	s.half = f.body_radius * f.size_mult + p_margin
	s._ref = weakref(f)
	s._held = f.global_position
	f.tree_exiting.connect(s._keep, CONNECT_ONE_SHOT)
	return s


## 지금 자리를 남긴다 (못박을 때, 그리고 적이 사라질 때: 남은 타는 그 자리에 떨어진다).
func _keep() -> void:
	_held = at


func foe() -> Enemy:
	return _ref.get_ref() as Enemy


## 지금부터 when초 뒤에 친다: 그 LOCK초 전에 자리를 못박고, 치고 나서 푼다.
func strike(ctx: SkillContext, when: float, dmg: int, beside: float, last: bool) -> void:
	var host := ctx.player.get_parent()
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(host, when - LOCK, func() -> void:
		_keep()
		_locks += 1)
	TickDelay.after(host, when, func() -> void:
		if CastLife.zone_of(ctx) == gen:  # 구역을 넘기면 안 친다 (쓰러짐은 _hit이 본다)
			_hit(ctx, dmg, beside, last)
		_locks -= 1)


## 못박은 자리에 있는 적만 맞는다. 반환: 맞힌 수 (시험).
func _hit(ctx: SkillContext, dmg: int, beside: float, last: bool) -> int:
	if over(ctx):
		return 0
	var f := foe()
	var n := 0
	for en in StrongestFoe.fair(ctx.enemies_in_radius(at, half), home, seek):  # 내달려 화면 밖이 된 적은 안 맞는다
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
