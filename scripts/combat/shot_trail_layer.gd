class_name ShotTrailLayer
extends Node2D
## 적 탄 보이기 층 (ShotTrailData, 사용자 12-08 "대포알도 안 보인다"): 전장(EnemySpawner) 하나에 하나.
## 날아가는 적 탄(EnemyArrow)마다 바닥 그림자·먹 자취·화살 밑 붓 획(총알은 종이빛 번짐)을, 포탄 공격(EnemyAttackData.lob) 예고 끝에는
## 포물선 포탄(CannonLob)을 붓 그림 넷(ShotInk)으로 모아 그린다 (탄 수와 상관없이 그리기 호출 많아야 넷). z는 탄 바로 밑.

const META := &"shot_trail_layer"

var _b := ShotInk.new()
var _was := false
## 이번 프레임 그린 탄·포탄 수 (재기·시험용).
var shots: int = 0
var lobs: int = 0
## 맡은 탄·포탄 쏘는 적 (등록한 것만 본다 — 전장 자식 모두를 프레임마다 훑지 않게, 독립 검토).
var _items: Array[Node2D] = []


## 탄(EnemyArrow) 또는 포탄 예고를 시작한 적을 그 부모(전장)의 층에 맡긴다 (층이 없으면 붙인다, 붙는 프레임 다음부터 그림).
static func ensure(n: Node2D) -> void:
	var host := n.get_parent() if n else null
	if host == null or not (host is EnemySpawner) or not ShotTrailData.default().enabled or host.is_queued_for_deletion():
		return
	var l: Variant = host.get_meta(META) if host.has_meta(META) else null
	var layer: ShotTrailLayer = l if l != null and is_instance_valid(l) else null
	if layer == null:
		layer = ShotTrailLayer.new()
		layer.name = "ShotTrailLayer"
		host.set_meta(META, layer)
		if host.is_inside_tree() and host.is_node_ready():  # 판 중엔 바로 붙인다 — 미루면 판을 한 틀 안에 내리는 시험(시뮬)에서 붙기 전에 고아로 남음 (18.7)
			host.add_child(layer)
		else:
			_attach.call_deferred(host, layer)
	if not layer._items.has(n):
		layer._items.append(n)


## 다음 틀에 전장에 붙인다. 그새 전장이 내려졌으면(판 끝·시험 정리) 층을 지운다 — 붙지 못한 층이 고아로 남던 것 (18.7 통합: 고아 노드).
static func _attach(host: Node, layer: ShotTrailLayer) -> void:
	if not is_instance_valid(layer):
		return
	if is_instance_valid(host) and host.is_inside_tree() and not host.is_queued_for_deletion():
		host.add_child(layer)
	else:
		layer.free()


## 적 탄 그림 z (EnemyArrow._ready): 켜져 있으면 기술 효과 위로.
static func shot_z() -> int:
	var d := ShotTrailData.default()
	return d.shot_z if d.enabled else 0


func _ready() -> void:
	z_as_relative = false
	z_index = ShotTrailData.default().shot_z - 1


func _process(_delta: float) -> void:
	var keep: Array[Node2D] = []
	for n in _items:  # 사라진 탄·예고 끝난 적은 뺀다
		if is_instance_valid(n) and not n.is_queued_for_deletion() and (n is EnemyArrow or _winding(n)):
			keep.append(n)
	_items = keep
	var on := _any()
	if on or _was:
		queue_redraw()  # 탄이 있는 동안 매 프레임, 다 사라진 프레임에 한 번 더 (지우기)
	_was = on


static func _lob_of(c: Node) -> ShotLobData:
	if not (c is Enemy):
		return null
	var a := (c as Enemy).attack
	if a == null or a.state != EnemyAttack.State.WINDUP or a.data == null or a.data.lob == null:
		return null
	return a.data.lob if CannonLob.progress(left(a), a.data.lob) >= 0.0 else null


static func _winding(n: Node) -> bool:
	return n is Enemy and (n as Enemy).attack != null and (n as Enemy).attack.state == EnemyAttack.State.WINDUP


## 포탄이 닿기까지 남은 초: 늦게 치기 한 박자(_holding, 지옥 속임수) 동안은 0 — 닿은 자리에 머문다 (다시 뜨지 않게, 독립 검토).
static func left(a: EnemyAttack) -> float:
	return 0.0 if a._holding else a.windup_left()


func _any() -> bool:
	for n in _items:
		if n is EnemyArrow or _lob_of(n) != null:
			return true
	return false


func _draw() -> void:
	var d := ShotTrailData.default()
	shots = 0
	lobs = 0
	for c in _items:
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if c is EnemyArrow:
			_paint_shot(c as EnemyArrow, d)
			shots += 1
			continue
		var lob := _lob_of(c)
		if lob:
			var e := c as Enemy
			var from := to_local(e.global_position) - Vector2(0.0, lob.muzzle_up)
			CannonLob.paint(_b, from, to_local(e.attack.target_point), CannonLob.progress(left(e.attack), lob), lob)
			lobs += 1
	_b.flush(self)


## 탄 하나: 그림자(바닥) → 먹 자취(뒤로, 탄 쪽이 굵음) → 화살은 붓 밑획, 총알은 종이빛 번짐(몸 뒤). 탄 그림 자체는 EnemyArrow가 위에 그린다.
func _paint_shot(a: EnemyArrow, d: ShotTrailData) -> void:
	var p := to_local(a.global_position)
	var dir := a.direction.normalized()
	var k := maxf(a.visual_scale, 1.0)
	var tail := minf(d.trail_len, a.traveled)  # 막 나온 탄은 지나온 만큼만
	_b.wash(p + Vector2(0.0, d.shadow_drop), Vector2(d.shadow_len * 0.5, d.shadow_width * 0.5) * k, dir.angle(), d.shadow_color)
	p += a.aside()  # 그림자는 줄 위(판정 자리), 나머지는 탄 그림을 따라
	dir = dir.rotated(a.tilt())
	if a.lift() > 0.0:  # 아직 높이 뜬 답 탄: 땅엔 그림자만 — 종이빛 테두리(받아칠 수 있음)는 낮아진 뒤에
		return
	if a.has_meta(PilsalReflectAnswer.DUD):  # 불 꺼진 답 화살 (지옥): 금빛 대신 뒤로 끌리는 잿빛 연기
		for i in 6:
			var u := (i + 1) / 6.0
			var back := minf(u * 210.0, a.traveled)
			var off := dir.orthogonal() * sin(a.traveled * 0.035 - i * 1.3) * 16.0 * u + Vector2(0, -34.0 * u)
			_b.wash(p - dir * (back + 40.0) + off, Vector2(34.0 + 30.0 * u, 15.0 + 15.0 * u), dir.angle() + 0.4 * sin(i * 2.1), Color(0.3, 0.29, 0.29, 0.8 * (1.0 - 0.75 * u)))
		return
	if a.low_from > 0.0:  # 필살 답 불화살: 이제 내달아 받을 수 있다 — 넓은 종이빛 대신 뜨거운 금빛 줄기와 흰 심 (메인 12-24)
		var pulse := 1.0 + 0.12 * sin(a.traveled * 0.09)
		_b.wash(p - dir * d.halo_len * 0.45 * k, Vector2(d.halo_len * 0.85, d.halo_width * 0.42 * pulse) * k, dir.angle(), Color(1.0, 0.76, 0.24, 0.95))
		_b.wash(p - dir * d.halo_len * 0.30 * k, Vector2(d.halo_len * 0.62, d.halo_width * 0.2) * k, dir.angle(), Color(1.0, 0.98, 0.88, 1.0))
		return
	var arrow := a.look == null  # 총알·포탄은 그림이 작고 어두워 종이빛 번짐 그대로
	if not arrow:
		_b.wash(p - dir * d.halo_len * 0.35 * k, Vector2(d.halo_len * 0.65, d.halo_width * 0.5) * k, dir.angle(), d.halo_color)
	if tail > 2.0 and (arrow or a.look.ink_tail):
		_b.tail(p, p - dir * tail, d.trail_width * k, d.trail_color)
	if arrow:
		_paint_streak(a, d, p, dir, k)


const HEAD_TIP := 24.0  ## 화살 그림의 촉 끝 (탄 앞 px, EnemyArrow._draw: 배율이 커져도 제자리)


## 화살: 촉 뒤 종이빛 타원 대신 (메인 12-28) 붓 한 획이 몸 밑에, 짧은 종이빛 획이 촉 밑에 깔리고, 깃 뒤로 가는 털이 끌린다.
## 정예·중장은 전장 원소색, 그 밖은 종이색. 탄이 지나온 만큼만 자란다.
func _paint_streak(a: EnemyArrow, d: ShotTrailData, p: Vector2, dir: Vector2, k: float) -> void:
	var c := a.streak if a.streak.a > 0.0 else d.halo_color
	var tip := p + dir * d.under_tip
	var back := minf(d.under_len * k, a.traveled + d.under_tip)
	if back > 8.0:
		_b.stroke(tip - dir * back, tip, d.under_width * k, Color(c.lerp(d.halo_color, d.under_pale), c.a))
		var nose := p + dir * HEAD_TIP
		_b.stroke(nose - dir * d.head_glow.y * k, nose + dir * d.head_glow.x, d.head_glow.z * k, d.halo_color)
	var from := d.streak_from * k
	var run := minf(d.streak_len * k, a.traveled - from)
	if a.streak.a > 0.0 and run > 8.0:  # 털은 끝이 가늘다 (꼬리 그림은 왼쪽이 가늘다)
		var side := dir.orthogonal() * d.streak_side.x * k
		_b.tail(p - dir * (from + run), p - dir * from, d.streak_width * k, a.streak)
		_b.tail(p - dir * (from + run * d.streak_side.y) + side * 1.6, p - dir * from + side, d.streak_width * d.streak_side.z * k, a.streak)
