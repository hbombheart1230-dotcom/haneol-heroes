class_name LaneBrush
extends RefCounted
## 화면을 가로지르는 한 줄 띠(BossMark BAND·ACROSS)의 제 붓 획 (36, EliteBrushData.lane): 한산 철포 한 줄, 명량 칼 줄 띠.
## 한 장을 길게 늘이면 널판처럼 보여, 제 비율의 획 몇이 한쪽 끝에서 다른 끝으로 잇달아 그어진다. 맞기 직전부터 그어져 맞는 틀에 줄이 다 찬다.
## 그림만 — 판정·때·예고는 BossMark를 읽기만.

const META := &"lane_brush"


## 이 표시를 제 획으로 긋는가 (순수): 영웅을 가로지르는 띠이고, 따로 걸린 그림이 없을 때.
static func takes(b: EliteBrushData, m: BossMarkData) -> bool:
	return b != null and b.lane != null and m != null and m.shape == BossMarkData.Shape.BAND and m.place == BossMarkData.Place.ACROSS \
		and m.hit == null and not m.band_fx and m.scatter_tex == null and m.top_vfx == null and not m.fold_paper


## 획들의 자리 (순수): [{a 시작, len, at 늦음의 몫 0~1}] — 띠 처음부터 끝까지 px쯤씩, 이음매가 비지 않게 OVER만큼 겹친다.
const OVER := 0.14


static func parts(pos: Vector2, dir: Vector2, length: float, px: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if length <= 1.0 or px <= 1.0:
		return out
	var n := maxi(roundi(length / px), 1)
	var each := length / n
	for i in n:
		var from := maxf(each * (i - OVER), 0.0) if i > 0 else 0.0
		out.append({"a": pos + dir * (from - length * 0.5), "len": each * (i + 1) - from, "at": float(i) / maxi(n - 1, 1)})
	return out


## 예고 시작 (BossElementFx.windup): 맞기 직전에 그어질 획을 걸어 둔다. 늦춘 예고는 따라가고, 끊기면 사라진다.
static func windup(e: Enemy) -> void:
	drop(e)
	var m := BossMark.marks_for(e)
	var b := EliteBrush.of(e)
	if not takes(b, m) or PilsalThreat.hides_tell(e.attack):
		return
	var aim := e.attack.aim_dir if e.attack.aim_dir.length_squared() > 0.01 else Vector2.DOWN
	var out := _cast(e, b, m, e.attack.target_point - aim * m.across_offset, aim.orthogonal(), m.band_length)
	var full := b.lane.draw_on + b.lane_roll
	var d := e.attack.data
	var who: WeakRef = weakref(e)
	for fx in out:
		fx.clock = func() -> float: return _follow(who.get_ref() as Enemy, d, full)
		fx._t = EliteBrush.lead_age(full, e.attack.strike_left())
	if not out.is_empty():
		e.set_meta(META, out)


static func _follow(e: Enemy, d: EnemyAttackData, full: float) -> float:
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.data != d:
		return NAN
	return EliteBrush.lead_age(full, e.attack.strike_left())


static func drop(e: Enemy) -> void:
	for x: Variant in e.get_meta(META, []):
		if is_instance_valid(x):
			(x as Node).queue_free()
	if e.has_meta(META):
		e.remove_meta(META)


static func _cast(e: Enemy, b: EliteBrushData, m: BossMarkData, pos: Vector2, dir: Vector2, length: float) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	var f := Feedback.instance
	if f == null or f.fx == null:
		return out
	_row(out, f.fx, b, b.lane, parts(pos, dir, length, b.lane_px), dir, m.band_width * b.lane_wide, FxWeightData.tier_of(e, e.attack.data))
	if b.lane_edge:  # 위쪽 가장자리의 밝은 결
		var up := dir.orthogonal() if dir.orthogonal().y < 0.0 else -dir.orthogonal()
		_row(out, f.fx, b, b.lane_edge, parts(pos + up * m.band_width * b.lane_edge_at.x, dir, length, b.lane_edge_at.z), dir, m.band_width * b.lane_edge_at.y, 0)
	return out


## 한 줄을 잇달아 긋는다.
static func _row(out: Array[ElementStrokeFx], to: Node, b: EliteBrushData, d: ElementStrokeData, at: Array[Dictionary], dir: Vector2, wide: float, tier: int) -> void:
	var i := 0
	for p in at:
		var fx := ElementStrokeFx.band(to, d, p["a"], dir, p["len"], wide, tier, false)
		if fx == null:
			continue
		fx.delay = b.lane_roll * float(p["at"])
		if i % 2 == 1:  # 이웃한 획이 같은 그림으로 안 보이게 뒤집는다
			fx.uv = Rect2(0, 1, 1, -1)
		out.append(fx)
		i += 1


## 띠가 맞는 순간 (EnemyAttackFx.mark): 제 획을 그었으면 true — 부르는 쪽은 옛 띠를 안 긋는다.
static func land(e: Enemy, m: BossMarkData, pos: Vector2, dir: Vector2, length: float) -> bool:
	if e == null or e.attack == null or not takes(EliteBrush.of(e), m):
		return false
	if length <= 1.0:  # 가려진 띠 (필살): 그리지 않는다
		drop(e)
		return true
	var b := EliteBrush.of(e)
	var out: Array = e.get_meta(META, [])
	if out.is_empty() or not out.all(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Node).is_queued_for_deletion()):
		drop(e)
		out = _cast(e, b, m, pos, dir, length)
	else:
		e.remove_meta(META)
		for fx: ElementStrokeFx in out:
			fx.clock = Callable()
			fx._t = b.lane.draw_on + b.lane_roll
	if b.lane_hit:
		var h := FxWeightData.data().hit(b.lane_hit, FxWeightData.tier_of(e, e.attack.data))
		BossHitFx.run(h, pos - dir * length * 0.5, pos + dir * length * 0.5, m.band_width)
	return not out.is_empty()
