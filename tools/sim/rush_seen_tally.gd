class_name RushSeenTally
extends RefCounted
## 적장의 돌진·찌르기가 화면에 보인 뒤 칠 때까지 몇 초였나 (메인 12-25: 4군 지옥 fg_rider가 화면 밖 505px에서 찔러 64). 한 판에 [rush-seen] 줄 하나, 게임은 읽기만.
## 적장 (중장·정예·대장)과 기마 (MountStride) 의 CHARGE·THRUST 예고마다. 보임 = 발이나 몸 가운데가 화면 안, 또는 그 난이도에서 그려지는 바닥 예고가 화면 안.
##   n 친 수 · off 예고 시작에 몸이 화면 밖 · cue 그중 가장자리 알림이 뜬 적 있음 · chain 그중 이어치기 · blind 끝까지 안 보인 채 침 · short 보인 뒤 0.6초 (지옥 0.45초)보다 짧게 침
##   hit 영웅이 맞은 수 · hoff·hshort 그중 off·short · low 가장 짧은 보인 초 (맞은 것) · all 가장 짧은 보인 초 (모두)
## 짧은 것은 하나마다 [rush-short] 줄로 자세히 (12개까지).

const LIMIT := 0.6
const LIMIT_HELL := 0.45
const LINES := 12

var _tree: SceneTree
var _p: Player
var _step: Callable
var _now := 0.0
var _live := {}  # 적 번호 → 지금 예고
var sum := {}
var _lines := 0


static func begin(tree: SceneTree, p: Player) -> RushSeenTally:
	var t := RushSeenTally.new()
	t._tree = tree
	t._p = p
	t._step = t._tick
	p.health.damaged.connect(t._on_damaged)
	tree.physics_frame.connect(t._step)
	return t


static func is_rush(d: EnemyAttackData) -> bool:
	return d != null and d.damage > 0 and d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]


func level() -> int:
	var rc: Variant = _p.get_parent().get("run_config") if is_instance_valid(_p) and _p.get_parent() else null
	return maxi(int(rc.difficulty_level), 0) if rc else 0


func limit() -> float:
	return LIMIT_HELL if level() >= 2 else LIMIT


func _tick() -> void:
	_now += 1.0 / 60.0
	if not is_instance_valid(_p):
		return
	var view := _view()
	for n in _tree.get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.attack == null or e.data == null or (CommanderMoves.tier_of(e) == CommanderMoves.Tier.NONE and not MountStride.is_mount(e)):
			continue
		var a := e.attack
		var id := e.get_instance_id()
		var r: Dictionary = _live.get(id, {})
		if a.state == EnemyAttack.State.WINDUP and is_rush(a.data):
			if r.is_empty() or int(r["serial"]) != a.windup_serial:
				if not r.is_empty() and not bool(r["done"]) and a.strikes > int(r["strikes"]):  # 치자마자 이어치기 예고
					_close(r)
				r = {"serial": a.windup_serial, "strikes": a.strikes, "t0": _now, "seen": -1.0, "off": not body_in(e, view), "cue": false, "chain": a._chain_hit,
					"id": String(e.data.id), "kind": String(EnemyAttackData.Kind.find_key(a.data.kind)), "dist": roundi(e.global_position.distance_to(_p.global_position)), "done": false, "out": roundi(out_px(e.global_position, view))}
				_live[id] = r
			if float(r["seen"]) < 0.0 and (body_in(e, view) or tell_in(a, view)):
				r["seen"] = _now
			r["cue"] = bool(r["cue"]) or (not view.has_point(e.global_position) and OffscreenShotCue.due(e, _p.global_position))
		elif not r.is_empty() and not bool(r["done"]) and a.strikes > int(r["strikes"]):
			_close(r)


## 맞음: 친 적의 이 예고에 적는다. 돌진은 친 틱에 바로 맞기도, 달리다 맞기도 한다.
func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	var src := MetaRef.valid(HitLog.cur) as Enemy
	if applied <= 0 or src == null:
		return
	var r: Dictionary = _live.get(src.get_instance_id(), {})
	if r.is_empty() or r.has("hit") or not is_rush(src.attack.last_struck if src.attack.last_struck else src.attack.data):
		return
	r["hit"] = applied
	if not bool(r["done"]):
		_close(r)
	var s := _of(r["id"])
	s["hit"] += 1
	s["hoff"] += int(r["off"])
	s["hshort"] += int(float(r["had"]) < limit())
	s["low"] = minf(s["low"], float(r["had"]))
	if float(r["had"]) < limit() or bool(r["off"]):
		_say(r, "hit %d" % applied)


func _close(r: Dictionary) -> void:
	r["done"] = true
	r["had"] = snappedf(_now - float(r["seen"]), 0.01) if float(r["seen"]) >= 0.0 else 0.0
	var s := _of(r["id"])
	s["n"] += 1
	s["off"] += int(r["off"])
	s["cue"] += int(bool(r["off"]) and bool(r["cue"]))
	s["chain"] += int(bool(r["off"]) and bool(r["chain"]))
	s["blind"] += int(float(r["seen"]) < 0.0)
	s["short"] += int(float(r["had"]) < limit())
	s["all"] = minf(s["all"], float(r["had"]))
	if float(r["had"]) < limit() or bool(r["off"]):
		_say(r, "struck")


func _say(r: Dictionary, what: String) -> void:
	_lines += 1
	if _lines <= LINES:
		print("[rush-short] %s %s %s 보인 초 %.2f 예고 %.2f 시작 거리 %d 화면 밖 시작 %s (%d px) 알림 %s 이어치기 %s" % [r["id"], r["kind"], what, r["had"], _now - float(r["t0"]), r["dist"], r["off"], r["out"], r["cue"], r["chain"]])


func _of(id: String) -> Dictionary:
	if not sum.has(id):
		sum[id] = {"n": 0, "off": 0, "cue": 0, "chain": 0, "blind": 0, "short": 0, "hit": 0, "hoff": 0, "hshort": 0, "low": 99.0, "all": 99.0}
	return sum[id]


## 발이 화면 가장자리에서 얼마나 밖인가 (안이면 0).
static func out_px(p: Vector2, view: Rect2) -> float:
	return p.distance_to(p.clamp(view.position, view.end))


## 발이나 몸 가운데가 화면 안.
static func body_in(e: Enemy, view: Rect2) -> bool:
	return view.has_point(e.global_position) or view.has_point(e.global_position - Vector2(0, CommanderSpacing.drawn(e).y * 0.5))


## 그려지는 바닥 예고의 가운데 줄이 화면에 든다.
static func tell_in(a: EnemyAttack, view: Rect2) -> bool:
	if not TellShowData.get_default().floor_visible(a, a.tell_level):
		return false
	var at := 0.0
	while at <= a.data.length:
		if view.has_point(a.aim_origin + a.aim_dir * at):
			return true
		at += 30.0
	return false


func _view() -> Rect2:
	var cam := _p.get_viewport().get_camera_2d()
	var sz := _p.get_viewport().get_visible_rect().size / cam.zoom if cam else Vector2(660, 1174)
	return Rect2((CameraView.center(cam) if cam else _p.global_position) - sz * 0.5, sz)


func finish(label: String, sd: int) -> void:
	if _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.disconnect(_step)
	print("[rush-seen] %s diff %d seed %d %s" % [label, level(), sd, JSON.stringify(sum)])
