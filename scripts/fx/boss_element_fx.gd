class_name BossElementFx
extends RefCounted
## 대장 원소 겹 거는 곳 (EnemyAttackFx.strike가 부름, 사용자 12-17): 맞닿음 순간에 벌의 원소(EnemyFxSet.element) 겹 하나 +
## 예고 자리 자국을 원소 자국으로. 스위치 '대장 원소'(BossElementSwitch)가 지금이면 아무것도 안 한다 (예전 그대로).


static func on(fx: EnemyFxSet) -> bool:
	return fx != null and fx.element != null and BossElementSwitch.now() != BossElementSwitch.Mode.NOW


## 맞닿음 원소 겹. ip = EnemyAttackFx.plan(IMPACT) 계획 (pos·dir·fit).
static func impact(fx: EnemyFxSet, kind: int, ip: Dictionary) -> void:
	if not on(fx) or ip.is_empty() or bool(ip.get("strip", false)):
		return
	var parent := _parent()
	if parent == null:
		return
	var pos: Vector2 = ip["pos"]
	var dir: Vector2 = ip.get("dir", Vector2.RIGHT)
	var r := maxf(float(ip.get("fit", 0.0)), 60.0)
	if BossElementSwitch.now() == BossElementSwitch.Mode.FLIPBOOK:
		var c := fx.element.cue_for(kind)
		if c:
			_cue(c, parent, pos, dir, r)
	else:
		ElementPropsFx.spawn(fx.element.props_for(kind), parent, pos, r)


## 예고 자리 자국: 원소가 켜져 있고 원소 자국이 있으면 그 그림으로 바꾼 사본 (벌마다 한 번), 아니면 m 그대로.
static var _marks := {}


static func mark(fx: EnemyFxSet, m: SkillVfxData) -> SkillVfxData:
	if m == null or not on(fx) or fx.element.mark_art == null:
		return m
	var e: SkillVfxData = _marks.get(m)
	if e == null:
		e = m.duplicate() as SkillVfxData
		e.ground_art = fx.element.mark_art
		_marks[m] = e
	return e


static func _cue(c: FlipbookCue, parent: Node, pos: Vector2, dir: Vector2, r: float) -> void:
	for more in c.also:
		if more != c:
			_cue(more, parent, pos, dir, r)
	var fwd := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var at := pos + (fwd * c.offset.x + fwd.orthogonal() * c.offset.y) * r
	FlipbookFx.spawn(c.flipbook, parent, at, fwd, r * c.fit_k if c.fit_k > 0.0 else 0.0)


static func _parent() -> Node:
	var fb := Feedback.instance
	if fb == null or fb.decals == null or not fb.decals.is_inside_tree():
		return null
	return fb.decals.get_parent()
