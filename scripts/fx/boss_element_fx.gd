class_name BossElementFx
extends RefCounted
## 대장 원소 그림 고르기·걸기 (12-20, 스위치 '대장 원소'): 새로이고 대장 벌에 원소(EnemyFxSet.element)가 있으면 그 꼴의 휘두름 그림 대신
## 원소 붓 획(ElementStrokeFx)을 건다. 판정·시간은 그대로 (EnemyAttackFx.strike가 정한 자리·방향을 읽기만).

## 부채꼴 연타가 번갈아 쓸리게 적마다 붙이는 표 (다음 쪽).
const SIDE_META := &"element_side"


## 예고 시작 (EnemyAttackFx.windup): 칼끝 붓 띠를 붙여 둔다 (휘두르는 구간에만 그림).
static func windup(e: Enemy) -> void:
	EnemyBladeTrail.ensure(e)


## 원소 획을 걸었으면 true (부르는 쪽은 그 꼴의 휘두름 그림을 그리지 않는다).
static func strike(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet, origin: Vector2, tier: int, size_k: float) -> bool:
	if fx == null or fx.element == null or d == null or not BossElementSwitch.is_on():
		return false
	var s := fx.element.strike_for(int(d.kind))
	var f := Feedback.instance
	if s == null or f == null or f.fx == null:
		return false
	if d.kind == EnemyAttackData.Kind.CONE:
		var side := next_side(e)
		return not ElementStrokeFx.cone(f.fx, s, origin, e.attack.aim_dir, d.radius, d.angle_degrees, side, tier,
			size_k).is_empty()
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE:
		return not ElementStrokeFx.ring(f.fx, s, origin, e.attack.aim_dir, d.radius, d.ring_inner, tier,
			size_k).is_empty()
	return false


## 원소 획과 같이 그릴 덩어리 그림 (지금 그림의 바람판, 없으면 null).
static func art(fx: EnemyFxSet, d: EnemyAttackData) -> SkillVfxData:
	if fx == null or fx.element == null or d == null:
		return null
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE:
		return fx.element.ring_art
	return fx.element.cone_art if d.kind == EnemyAttackData.Kind.CONE else null


## 이 적의 다음 쓸 쪽 (+1, -1, +1 …).
static func next_side(e: Node) -> float:
	var s := float(e.get_meta(SIDE_META)) if e.has_meta(SIDE_META) else -1.0
	s = -s
	e.set_meta(SIDE_META, s)
	return s
