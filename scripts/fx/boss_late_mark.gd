class_name BossLateMark
extends RefCounted
## 대장 기술이 친 뒤 바닥에 남는 자국 (BossElementSet.late): BossElementFx에서 뗌 (30). EnemyAttackFx.strike가 부른다.

## 친 뒤 바닥 자국 (BossElementSet.late, 12-22 효과 볼륨): 바닥 층에 시차를 두고 깔림.
static func lay(fx: EnemyFxSet, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2, drawn: SkillVfxData = null) -> void:
	if not BossElementFx.on(fx) or d == null or fx.element_set().late == null or BossElementFx.clears_donut(fx, d, drawn):
		return
	if d.kind == EnemyAttackData.Kind.PULL:
		if not fx.element_set().pull_marks:
			return
		_band(fx.element_set(), d, origin, aim)
		return
	if d.radius <= 0.0 or stack(fx.element_set(), d) == null:
		return
	var pos: Variant = spot(fx.element_set(), d, origin, target, aim)
	var dec := ArtTrim.layer_or(EnemyAttackFx.floor_layer()) if pos != null else null
	if dec != null:
		var k := fx.element_set().late_k
		if d.kind == EnemyAttackData.Kind.CONE and fx.element_set().late_cone_k > 0.0:
			k = fx.element_set().late_cone_k
		VfxStack.play(stack(fx.element_set(), d), dec, pos, aim, d.radius * k)


## 이 기술 뒤에 깔 자국 (부채꼴은 late_cone이 있으면 그것). 손질한 기술(ArtTrim)은 late_cone 말고는 안 깐다 (null).
static func stack(s: BossElementSet, d: EnemyAttackData) -> VfxStackData:
	if s.late_cone and d.kind == EnemyAttackData.Kind.CONE:
		return s.late_cone
	return null if ArtTrim.listed(s, d) else s.late


## late 자리 (안 깔면 null): late_moves에 없는 기술·그 밖 모양은 null. 온 둘레(360°) 부채꼴은 몸 자리 (12-22 죽림공 대숲 낫질).
static func spot(s: BossElementSet, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2) -> Variant:
	if not s.late_moves.is_empty() and not s.late_moves.has(d.move_name):
		return null
	match int(d.kind):
		EnemyAttackData.Kind.SLAM:
			return target
		EnemyAttackData.Kind.CONE:
			return origin if d.angle_degrees >= 360.0 else origin + aim * d.radius * EnemyAttackFx.FAN_CENTER_K
		EnemyAttackData.Kind.SHOCKWAVE:
			return origin
	return null


## 당기기 띠 late 자리 (12-22 갈고리 볼륨): late_moves에 든 당기기면 띠 길이를 따라 띠 폭 간격의 점들, 아니면 빈 배열.
## 반지름 = 띠 폭 반 (판정 띠 안에만).
static func band_points(s: BossElementSet, d: EnemyAttackData, origin: Vector2, aim: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if d.kind != EnemyAttackData.Kind.PULL or d.width <= 0.0 or d.length <= 0.0:
		return out
	if not s.late_moves.is_empty() and not s.late_moves.has(d.move_name):
		return out
	var dir := aim.normalized() if aim != Vector2.ZERO else Vector2.RIGHT
	var n := clampi(int(d.length / d.width), 1, 8)
	for i in n:
		out.append(origin + dir * d.length * (float(i) + 0.5) / float(n))
	return out


static func _band(s: BossElementSet, d: EnemyAttackData, origin: Vector2, aim: Vector2) -> void:
	var pts := band_points(s, d, origin, aim)
	var dec := EnemyAttackFx.floor_layer() if not pts.is_empty() else null
	if dec == null:
		return
	for p in pts:
		VfxStack.play(s.late, dec, p, aim, d.width * 0.5)
