class_name StrikeLead
extends Node
## 적장(정예·중장·대장)의 공격 획을 맞기 LEAD초 전부터 그어, 맞는 틀에 다 그어지게 한다 (35, 메인 12-28 전수 조사: 거의 모든 획이 맞는
## 순간에야 그어지기 시작해 10~14틀 늦게 다 그어졌다). 그림의 시계만 앞당긴다 — 판정·예고 길이·피하는 시간은 그대로.
## 예고 시작에 걸어 두고(arm), 때가 되면 EnemyAttackFx.draw를 미리 부른 뒤 새로 생긴 획·그림의 나이를 남은 초에 맞춘다. 바닥 자국·먼지·흔들림·
## 그어지지 않는 그림은 맞는 틀까지 붙잡아 둔다. 예고가 끊기거나 겨눔이 바뀌면 지우고, 바뀐 겨눔은 예전처럼 맞는 틀에 새로 긋는다.
## 솟는 터짐·땅 갈라짐처럼 맞는 순간 터지는 그래픽(BossElementFx.burst)은 원래 제때라 앞당기지 않는다.

const LEAD := 0.12
const META := &"strike_lead"
const TURN := 0.06  ## 겨눔이 이만큼(rad) 넘게 돌았으면 다시 긋는다
const SLIP := 12.0  ## 맞는 자리가 이만큼(px) 넘게 옮겨졌으면 다시 긋는다

static var _early := false
static var _later: Array[Callable] = []

var enemy: Enemy
var data: EnemyAttackData
var _serial := 0
var _aim: Array = []
var _body := Vector2.ZERO
var _lent: Array[SkillVfxData] = []
var _shape: Dictionary = {}  # 획 → 제 쓸기·폭 (맞는 틀에 되돌림)
var _on := false
var _strokes: Array = []  # [노드, 다 그어지는 나이]
var _held: Array[Node] = []  # 맞는 틀까지 감춘 노드 (먼지 등)
var _arts: Array = []  # [목록, 조각, 다 그어지는 나이]
var _marks: Array = []  # [목록, 조각]: 맞는 틀에 넣을 것
var _calls: Array[Callable] = []
var _done := false  # 넘겨준 뒤
var _keep: Array = []  # 넘겨준 뒤 머무는 것 [획 또는 조각, 멈춘 나이, 남은 초]


## 맞은 뒤 흐른 초 (순수): 미리 그은 그림은 맞은 때부터 센다 — 몸·발 고리를 비키는 흐려짐(BossClearView)이 맞기 전에 오지 않게.
static func since(it: Dictionary) -> float:
	return float(it["t"]) - float(it.get("early", 0.0))


## 남은 진하기 1~0 (순수): 맞는 틀이 가장 진하다. k = 이 그림의 0~1 나이.
static func left(it: Dictionary, k: float) -> float:
	var early := float(it.get("early", 0.0))
	var rest := float(it.get("rest", 0.0))  # 더 머무는 초 (StrikeSnap)
	return 1.0 - k if early <= 0.0 else clampf(1.0 - (since(it) - rest) / maxf(float(it["life"]) - early - rest, 0.001), 0.0, 1.0)


## 맞는 틀에 할 일 (흔들림·바닥 자국): 미리 긋는 중이면 붙잡아 두고, 아니면 바로. now = 붙잡지 않는 것 (층째 움직이는 그림의 겹).
static func at_hit(f: Callable, now: bool = false) -> void:
	if _early and not now:
		_later.append(f)
	else:
		f.call()


## 예고 시작 (EnemyAttackFx.windup): 미리 그을 수 있는 공격이면 걸어 둔다.
static func arm(e: Enemy) -> StrikeLead:
	drop(e)
	var f := Feedback.instance
	var d := e.attack.data if e.attack else null
	if d == null or f == null or f.fx == null or not f.fx.is_inside_tree() or not fits(e, d):
		return null
	var n := StrikeLead.new()
	n.enemy = e
	n.data = d
	n._serial = e.attack.windup_serial
	f.fx.add_child(n)
	e.set_meta(META, n)
	return n


static func drop(e: Enemy) -> void:
	var n := MetaRef.live(e, META) as StrikeLead
	if n:
		n._drop()
	if e.has_meta(META):
		e.remove_meta(META)


## 치는 순간 (EnemyAttackFx.strike): 미리 그어 둔 것이 지금 겨눔 그대로면 넘겨주고 true (부르는 쪽은 다시 긋지 않는다).
static func land(e: Enemy, d: EnemyAttackData) -> bool:
	var n := MetaRef.live(e, META) as StrikeLead
	if n == null:
		return false
	e.remove_meta(META)
	if not n._on or n.data != d or not n._same():
		n._drop()
		return false
	n._release()
	return true


## 미리 긋는 공격인가: 획·그림으로 치는 것만. 돌진은 달리는 몸이 끄는 획이라 몸과 함께, 맞는 순간 터지는 그래픽·디버프 제 그림·화살·이미 미리 긋는 획(before_hit)은 아니다.
static func fits(e: Enemy, d: EnemyAttackData) -> bool:
	if d.kind == EnemyAttackData.Kind.SHOOT or d.kind == EnemyAttackData.Kind.CHARGE or BossDebuff.own_art(d) or (BossFrenzySkill.is_move(d) and d.debuff != null) or StrikeLeadData.skips(e, d) or StrikeLeadData.snaps(e, d):
		return false
	var own := EliteBrush.of(e)  # 제 붓 획을 가진 정예·중장: 스스로 맞기 전부터 긋고 땅도 답한다 (두 번 긋지 않게)
	if own and (EliteBrush.led(own, d) or EliteBrush.chains(own, d) or (not own.cut_leads and EliteBrush.cuts(own, d))):
		return false
	var fx: EnemyFxSet = EliteBrush.dressed(e.data.attack_fx, d) if e.data else null
	if fx == null or PilsalThreat.hides_tell(e.attack) or LassoSnareFx._of(e, d) != null or FirePool.of(d) != null or RoadFx.of(fx, d) != null:
		return false
	var b := BossElementFx.band_brush(fx, d)
	if b != null and b.before_hit:
		return false
	if (d.leap and d.leap_land_vfx and fx.hits.has(d.leap_land_vfx)) or (d.marks and d.marks.jaws):
		return false
	var h := BossHitFx.pick(e, d, fx)
	var s := fx.element_set()
	var id := BossElementFx.move_id(d)
	if (h is BossHitData and (d.kind == EnemyAttackData.Kind.SLAM or s == null or s.cut_for(id, d) == null)) or (h is ElementStrokeData and d.kind == EnemyAttackData.Kind.SLAM):  # 벤 자국이 있는 베기는 그 획만 그린다
		return false
	return s == null or not (s.jars.has(id) or s.spike_leaps.has(id) or s.bursts.has(id))


func _process(delta: float) -> void:
	if _done:
		_stay(delta)
		return
	var a := enemy.attack if is_instance_valid(enemy) else null
	if a == null or a.data != data or a.windup_serial != _serial or a.state != EnemyAttack.State.WINDUP:
		_drop()
		return
	var left := a.strike_left()
	if left > LEAD:
		return
	if not _on:
		_start()
	elif not _same():
		_drop()
		return
	_follow()
	_age(clampf(1.0 - left / LEAD, 0.0, 1.0))


func _now() -> Array:
	var a := enemy.attack
	return [a.aim_dir, a.aim_origin, a.target_point]


## 겨눔이 그대로인가 (몸을 따라가는 부채꼴·고리는 방향만 본다).
func _same() -> bool:
	var n := _now()
	if absf((_aim[0] as Vector2).angle_to(n[0])) > TURN:
		return false
	return _rides() or ((_aim[1] as Vector2).distance_to(n[1]) <= SLIP and (_aim[2] as Vector2).distance_to(n[2]) <= SLIP)


func _rides() -> bool:
	return data.kind == EnemyAttackData.Kind.CONE or data.kind == EnemyAttackData.Kind.SHOCKWAVE


func _start() -> void:
	_on = true
	_aim = _now()
	_body = enemy.global_position
	if PilsalShapeFx.took(enemy):  # 필살의 새 모양은 치는 그림이 따로
		_drop()
		return
	var host := Feedback.instance.fx
	var kids := {}
	for c in host.get_children():
		kids[c] = true
	var had := {}
	for l in layers():
		had[l] = [l._items.size(), l._strips.size(), l.pieces._sets.size(), l.ground._items.size()]
	_early = true
	_later = []
	EnemyAttackFx.draw(enemy, data)
	_early = false
	_calls = _later
	_later = []
	for c in host.get_children():
		if kids.has(c) or c is VfxDecals:
			continue
		var full := _full(c)
		if full > 0.0:
			_strokes.append([c, full])
			c.set_process(false)
			if c is FlowRibbonFx: c.get_children().map(_hold)  # 띠 끝에서 부딪치는 조각은 맞는 틀에
		else:
			_hold(c)
	for l in layers():
		_take(l, had.get(l, [0, 0, 0, 0]))
	_inside(true)


func _hold(c: Node) -> void:
	if c is CanvasItem and (c as CanvasItem).visible:
		_held.append(c)
		c.set_process(false)
		(c as CanvasItem).visible = false


## 맞기 전에는 예고 원 안에서만 긋고 (붉은 표시를 넘지 않게), 맞는 틀에 제 크기로 터진다.
func _inside(on: bool) -> void:
	var band := data.kind == EnemyAttackData.Kind.THRUST or data.kind == EnemyAttackData.Kind.PULL
	if data.radius <= 1.0 and not band:
		return
	for s in _strokes:
		var x := MetaRef.valid(s[0]) as ElementStrokeFx
		if x and x.line_len <= 0.0 and not band:
			var out := x.radius * maxf(x.spiral_in, x.spiral_out) + x.width * maxf(x.data.grow, 1.0) * 0.5
			x.scale = Vector2.ONE * (minf(1.0, data.radius / maxf(out, 1.0)) if on else 1.0)
		if x and on:
			_shape[x.get_instance_id()] = [x.half, x.shift, x.width, x.twist_amp]
			narrow(x, data, _aim[0])
		elif x and _shape.has(x.get_instance_id()):
			var was: Array = _shape[x.get_instance_id()]
			x.half = was[0]; x.shift = was[1]
			x.width = was[2]; x.twist_amp = was[3]
	for a in _arts:
		var it: Dictionary = a[1]
		if not it.has("size"):
			continue
		if on:
			it["_lead_size"] = it["size"]
			it["size"] = minf(it["size"], room(data, (it["pos"] as Vector2).distance_to(_body)) / maxf(float(it["grow"]), 1.0))
		else:
			it["size"] = it["_lead_size"]


## 맞기 전의 획: 부채꼴은 그 각 안에서 다 그어지게 쓸기를 좁히고, 띠는 폭 안으로 가늘게.
static func narrow(x: ElementStrokeFx, d: EnemyAttackData, aim: Vector2) -> void:
	if x.line_len > 0.0:
		if d.kind == EnemyAttackData.Kind.THRUST or d.kind == EnemyAttackData.Kind.PULL:
			x.width = minf(x.width, d.width * 0.7 / maxf(x.data.grow, 1.0))
			x.twist_amp = minf(x.twist_amp, d.width * 0.15)
		return
	if d.kind != EnemyAttackData.Kind.CONE or d.angle_degrees >= 360.0:
		return
	var t := x._t
	x._t = _full(x)
	for i in 14:
		x._build(0.0, 1.0)
		if spill(x._pts, aim) <= deg_to_rad(d.angle_degrees * 0.5):
			break
		x.half *= 0.86
		x.shift *= 0.86
	x._t = t


## 겨눈 쪽에서 가장 많이 벗어난 각 (순수, 몸 기준 점들).
static func spill(pts: PackedVector2Array, aim: Vector2) -> float:
	var most := 0.0
	for p in pts:
		most = maxf(most, absf(aim.angle_to(p)))
	return most


## 예고 표시 안에 들어가는 그림 지름 (순수): far = 몸에서 그림 가운데까지. 띠는 폭, 부채꼴은 그 자리의 폭 (몸에서 휘두르는 그림은 부채꼴 결을 따라 그어지니 그대로).
static func room(d: EnemyAttackData, far: float) -> float:
	if d.kind == EnemyAttackData.Kind.THRUST or d.kind == EnemyAttackData.Kind.PULL:
		return maxf(d.width, 1.0)
	if d.kind == EnemyAttackData.Kind.CONE and d.angle_degrees < 360.0 and far > d.radius * 0.25:
		return maxf(sqrt(2.0) * minf(d.radius - far, far * sin(deg_to_rad(minf(d.angle_degrees * 0.5, 90.0)))), 24.0)  # 네모 그림의 모서리까지 안에
	return d.radius * 2.0


## 적 그림이 놓이는 층들 (손질 층 ArtTrim 포함).
static func layers() -> Array[VfxDecals]:
	var out: Array[VfxDecals] = []
	if Feedback.instance == null or Feedback.instance.fx == null:  # 화면 없는 판 (시뮬)
		return out
	out.append(EnemyAttackFx.floor_layer())
	for c in Feedback.instance.fx.get_children():
		if c is VfxDecals and not out.has(c):
			out.append(c)
	return out


## 다 그어지는 나이 (0 = 그어지는 획이 아님).
static func _full(n: Node) -> float:
	if n is ElementStrokeFx:
		return (n as ElementStrokeFx).data.draw_on + maxf((n as ElementStrokeFx).delay, 0.0)  # 뒤따르는 획까지 맞는 틀에 다
	if n is BladeCutFx or n is PushStrokeFx or n is FlowRibbonFx or n is FlowLineFx:
		return float(n.data.draw)
	return 0.0


func _take(l: VfxDecals, had: Array) -> void:
	if l.has_meta(ArtTrim.TWEEN):  # 층째 튀어나가는 그림 (밀어내기·도끼 내려찍기): 다 벌어지는 때가 맞는 틀이 되게 함께 앞당겼으니 온전히 뜨지 않고 그어지게
		for i in range(mini(had[0], l._items.size()), l._items.size()):
			var v: SkillVfxData = l._items[i]["data"]
			if not StrokeReveal.owns(v):
				StrokeReveal.adopt(v, BossBrush.KEY)
				_lent.append(v)
	_sort(l._items, mini(had[0], l._items.size()), func(it: Dictionary) -> float: return StrokeReveal.draw_on_of(it["data"]) if StrokeReveal.owns(it["data"]) else 0.0)
	_sort(l._strips, mini(had[1], l._strips.size()), func(it: Dictionary) -> float: return (it["swing"] as SwingStripData).draw if it.has("swing") and it["swing"] else 0.0)
	_sort(l.pieces._sets, mini(had[2], l.pieces._sets.size()), func(it: Dictionary) -> float: return StrokeReveal.pieces_on(it["data"]))
	_sort(l.ground._items, mini(had[3], l.ground._items.size()), func(_it: Dictionary) -> float: return 0.0)


## 새로 놓인 조각: 그어지는 것은 나이를 맞추고, 아닌 것은 빼 두었다 맞는 틀에 넣는다.
func _sort(list: Array, from: int, full_of: Callable) -> void:
	for i in range(list.size() - 1, from - 1, -1):
		var it: Dictionary = list[i]
		var full: float = full_of.call(it)
		if full > 0.0:
			_arts.append([list, it, full])
		else:
			_marks.push_front([list, it])
			list.remove_at(i)


## 걸으며 치는 몸을 따라간다 (부채꼴·고리).
func _follow() -> void:
	var by := enemy.global_position - _body
	if by == Vector2.ZERO or not _rides():
		return
	_body = enemy.global_position
	for s in _strokes:
		if is_instance_valid(s[0]):
			(MetaRef.valid(s[0]) as Node2D).global_position += by
	for a in _arts:
		for k in ["pos", "a", "b"]:
			if (a[1] as Dictionary).has(k):
				a[1][k] += by


func _age(k: float) -> void:
	for s in _strokes:
		if is_instance_valid(s[0]):
			s[0]._t = float(s[1]) * k
			s[0]._process(0.0)
	for a in _arts:
		a[1]["t"] = float(a[2]) * k


## 맞는 틀: 다 그어진 채로 제 시계에 넘기고, 붙잡아 둔 것을 푼다.
func _release() -> void:
	_follow()
	_age(1.0)
	_inside(false)
	for a in _arts:
		var it: Dictionary = a[1]
		if it.has("size") and it.has("rot") and not it.has("start"):  # 그림: 맞은 뒤에 머무는 시간은 예전만큼 (짧은 겹이 맞는 틀에 사라지지 않게)
			it["life"] = float(it["life"]) + float(a[2])
			it["early"] = float(a[2])
		else:
			it["life"] = maxf(float(it["life"]), float(a[2]) + 0.05)
			_keep.append([it, float(a[2]), float(a[2])])
	for s in _strokes:
		if is_instance_valid(s[0]):
			_keep.append([s[0], float(s[1]), float(s[1])])
	_strokes.clear(); _arts.clear()
	_done = true
	_give_back()
	for n in _held:
		if is_instance_valid(n):
			n.set_process(true)
			(n as CanvasItem).visible = true
	for m in _marks:
		(m[0] as Array).append(m[1])
	for c in _calls:
		c.call()
	StrikeSnap.rest(enemy, data)


## 맞은 뒤: 다 그어진 획은 미리 그은 만큼 그대로 머물렀다가 제 시계로 마른다 (예전보다 일찍 마르지 않게).
func _stay(delta: float) -> void:
	for i in range(_keep.size() - 1, -1, -1):
		var k: Array = _keep[i]
		k[2] -= delta
		if k[0] is Dictionary:
			k[0]["t"] = k[1]
		elif not is_instance_valid(k[0]):
			_keep.remove_at(i)
			continue
		if k[2] <= 0.0:
			if not (k[0] is Dictionary):
				(MetaRef.valid(k[0]) as Node).set_process(true)
			_keep.remove_at(i)
	if _keep.is_empty():
		queue_free()


## 잠깐 들인 그림은 돌려준다: 같은 그림을 쓰는 목록 밖 기술이 달라지지 않게.
func _give_back() -> void:
	for v in _lent:
		StrokeReveal.release(v)
	_lent.clear()


func _drop() -> void:
	_give_back()
	for s in _strokes:
		if is_instance_valid(s[0]):
			(MetaRef.valid(s[0]) as Node).queue_free()
	for n in _held:
		if is_instance_valid(n):
			n.queue_free()
	for a in _arts:
		var list: Array = a[0]
		for i in range(list.size() - 1, -1, -1):
			if is_same(list[i], a[1]):
				list.remove_at(i)
	for l: Array in [_strokes, _held, _arts, _marks, _calls]:
		l.clear()
	set_process(false)
	queue_free()
