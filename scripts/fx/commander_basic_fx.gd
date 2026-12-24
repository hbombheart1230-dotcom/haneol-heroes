class_name CommanderBasicFx
extends RefCounted
## 대장 평타 그래픽 쓸기 (12-23 메인, 25용): 칼끝을 따라가는 띠는 칼이 몸 가까이에서 돌고 맞는 곳이 그 앞이라 안 맞았다 (12-22에 뺀 까닭).
## 대신 맞는 판정을 따라 그림 없이 엔진이 그리는 한 획 (FlowRibbonFx 부채 / FlowLineFx 곧은 줄). 평타 칼질이 닿는 순간 (EnemyAttackFx.strike).
## 값은 CommanderBasicData.flow(평타)·skill_flow(이미 있는 칼 베기) (대장마다 자료), 비어 있으면 안 그린다. 기술보다 가늘고 짧다 (폭 0.47배, 총 0.25초).


## 평타 칼질 d가 닿았다: 줄에 flow가 있으면 판정 모양대로 그리고 true.
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	var f := Feedback.instance
	var t := CommanderBasic.table()
	var row := t.raw(e.data.id) if t and e.data else null
	var flow: FlowRibbonData = null
	if row:
		flow = row.flow if CommanderBasic.is_basic(d) else (row.skill_flow if d.swept() or row.skill_moves.has(StringName(d.move_name)) else null)
	var el: BossElementSet = e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	if el and el.own_sweep and d.swept() and f and f.fx and e.attack:
		var sx := d.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, e.attack.aim_dir)
		var sw := (sx[1] as Vector2) - (sx[0] as Vector2)
		var fill := el.own_sweep.band_fill
		return ElementStrokeFx.band(f.fx, el.own_sweep, (sx[0] as Vector2) - sw * (fill - 1.0) * 0.5, sw, sw.length() * fill, float(sx[2]) * fill) != null
	if flow == null and el and (d.swept() or (d.kind == EnemyAttackData.Kind.THRUST and d.track and el.own_band == null)):
		flow = el.sweep_flow  # 평타 표에 줄이 없는 대장. 내려 찍는 띠도 제 띠 획이 없으면 같은 획 (갈다합 도끼, 12-24)
	if flow == null or f == null or f.fx == null or e.attack == null:
		return false
	var aim := e.attack.aim_dir
	if d.kind == EnemyAttackData.Kind.CONE:
		var side := float(d.sweep_side) if d.sweep_side != 0 else -1.0
		return FlowRibbonFx.cone(f.fx, flow, e.global_position, aim, d.radius, d.angle_degrees, side) != null
	if d.swept():  # 가로로 쓰는 띠 (12-24): 칼이 가는 쪽으로 띠를 따라 한 획 — 찌르기용 끝 조각 대신 (EnemyAttackFx.strike가 여기서 끝낸다)
		var ax := d.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, aim)
		var way := (ax[1] as Vector2) - (ax[0] as Vector2)
		return FlowLineFx.line(f.fx, flow, ax[0], way.normalized(), way.length(), float(ax[2])) != null
	if d.kind == EnemyAttackData.Kind.THRUST:
		var origin := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
		return FlowLineFx.line(f.fx, flow, origin, aim, d.length, d.width) != null
	return false
