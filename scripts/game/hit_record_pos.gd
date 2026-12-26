class_name HitRecordPos
extends RefCounted
## 맞은 기록의 자리 줄 (32, 사용자 12-26 "막 차원이동하더라, 맵을 날아다니고"): 무엇이 튀었는지 다음엔 기록으로 바로 가린다.
## 같은 파일·같은 칸(HitRecord.COLUMNS), row=jump. kind = body 영웅 몸 · hop 구역 넘기 · view 보이는 몸(3D 엉덩이 뼈)이 몸 자리에서 벗어남 ·
## cam 화면 · foe 화면 안의 적. 판 끝에 row=viewmax 한 줄 (보이는 몸이 가장 벗어난 거리와 그때 동작). HitRecordLog가 켜질 때만(시험판) 있고 읽기만 한다.

## 한 틱에 이만큼(px) 넘게 옮겨지면 튄 것. 내닫거나 날아가는 틱은 60px을 넘기도 하므로 따로 (순신 내닫기 61px, 긴 날아감 86px).
const BODY := 60.0
const BODY_DASH := 100.0
const FOE := 200.0
## 보이는 몸: 순신의 순간이동 벰이 그림만 210px까지 나가고, 날아가면 240px 뜬다. 화면: 60분의 1초마다.
const VIEW := 300.0
const CAM := 120.0
## 한 판 줄 수 (적 / 나머지).
const FOE_LINES := 30
const LINES := 40

var foe_lines := 0
var hero_lines := 0
## 보이는 몸이 가장 벗어난 때 {"d", "off", "anim", "state"}.
var worst := {"d": 0.0, "off": Vector2.ZERO, "anim": "-", "state": "-"}
var zone_hop: ZoneHop
var _looked := false
var _last := Vector2.INF
var _last_dash := false
var _seen := {}
var _cam := Vector2.INF
var _home := Vector2.INF
var _out := false
var _bones: Live3DBonePoints


## 구역 번호 (0부터, 구역이 없는 전장은 빈칸).
func zone(main: Node) -> Variant:
	if not _looked:
		_looked = true
		for c in main.get_children():
			if c is ZoneHop:
				zone_hop = c
	return _zone()


func _zone() -> Variant:
	return zone_hop.plan.current if zone_hop and zone_hop.plan.active() else ""


func hopping() -> bool:
	return zone_hop != null and zone_hop.state == ZoneHop.State.HOP


## 물리 틱마다 (모두 움직인 뒤): 튄 몸과 적의 줄들. view = 화면에 보이는 세계 사각형을 주는 함수 (튀었을 때만 부른다).
func step(main: Node, p: Player, foes: Array, view: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var z: Variant = zone(main)
	var at := p.global_position
	var dash := p.is_dashing() or p.knock.active()
	if _last != Vector2.INF:
		var d := at.distance_to(_last)
		if d > (BODY_DASH if dash or _last_dash else BODY) and hero_lines < LINES:
			hero_lines += 1
			out.append(_row(p, "hop" if hopping() else "body", d, at, _last, z))
	_last = at
	_last_dash = dash
	for o in foes:
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.data == null:
			continue
		var id := e.get_instance_id()
		var now := e.global_position
		var was: Vector2 = _seen.get(id, now)
		_seen[id] = now
		if was.distance_squared_to(now) <= FOE * FOE or foe_lines >= FOE_LINES or e.health.is_dead():
			continue
		var r: Rect2 = view.call()
		if not (r.has_point(was) or r.has_point(now)):
			continue
		foe_lines += 1
		var h := _row(p, "foe", was.distance_to(now), now, was, z)
		h["enemy"] = String(e.data.id)
		h["rank"] = HitRecordDash.rank_of(e)
		h["vis0"] = int(r.has_point(was))
		h["vis"] = int(r.has_point(now))
		h["state"] = "%s+st%d%s%s" % [e.attack.data.anim if e.attack and e.attack.data else "-", e.attack.state if e.attack else -1,
			"+rise" if SpawnEntry.rising(e) else "", "+hidden" if EnemyLeap.is_hidden(e) else ""]
		out.append(h)
	if _seen.size() > 400:
		_seen.clear()  # 죽은 적의 번호 (다음 틱부터 다시 본다)
	return out


## 그리는 틀마다: 보이는 몸과 화면이 튄 줄들. cam = 화면 가운데.
func look(p: Player, cam: Vector2, delta: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var was := _cam
	_cam = cam
	if hopping():  # 넘는 동안은 그림이 420px 뜨고 화면도 새 구역으로 건너뛴다 (hop 줄이 있다)
		_cam = Vector2.INF
		return out
	var off := shown(p) - p.global_position
	if _home == Vector2.INF:
		_home = off
	off -= _home
	var far := off.length()
	if far > float(worst["d"]):
		worst = {"d": far, "off": off, "anim": anim_of(p), "state": state_of(p)}
	if far > VIEW and not _out and hero_lines < LINES:  # 나간 순간 한 번
		hero_lines += 1
		out.append(_row(p, "view", far, p.global_position, p.global_position, _zone(), off))
	_out = far > VIEW
	if was != Vector2.INF and was.distance_to(cam) > CAM * maxf(delta * 60.0, 1.0) and hero_lines < LINES:
		hero_lines += 1
		out.append(_row(p, "cam", was.distance_to(cam), p.global_position, was, _zone(), off))
	return out


## 판 끝 한 줄.
func last_row(p: Player) -> Dictionary:
	return {"row": "viewmax", "dist": roundi(worst["d"]), "state": worst["state"], "x": roundi(p.global_position.x), "y": roundi(p.global_position.y),
		"note": "off=%s;anim=%s" % [cell(worst["off"]), worst["anim"]]}


## 보이는 몸의 자리 (세계): 3D 몸이면 엉덩이 뼈가 그려지는 자리, 아니면 그림 가운데.
func shown(p: Player) -> Vector2:
	var v := p.get_node_or_null(^"PlayerView") as PlayerView
	if v == null or v._sprite == null:
		return p.global_position
	var sp := v._sprite
	var rig := MetaRef.valid(v.get(&"rig")) as Node
	if rig == null:
		return sp.global_position
	if _bones == null:
		_bones = Live3DBonePoints.new(rig, PackedStringArray(["Hips"]))
	elif _bones.rig != rig:  # 영웅이 바뀌었다
		_bones.rebind(rig)
	if not _bones.ready() or _bones.ids[0] < 0:
		return sp.global_position
	var port := MetaRef.valid(rig.get(&"viewport")) as SubViewport
	if port == null:  # 3D 칸이 먼저 지워졌다
		return sp.global_position
	return sp.global_transform * (_bones.px(0) - Vector2(port.size) * 0.5 + sp.offset)


static func anim_of(p: Player) -> String:
	var v := p.get_node_or_null(^"PlayerView") as PlayerView
	return String(v._sprite.animation) if v and v._sprite else "-"  # current_anim()은 상태를 고쳐 쓴다 (여기선 읽기만)


## 영웅 상태: 맞은 기록의 것 + 날아감·묶임·눈보라 같은 바람.
static func state_of(p: Player) -> String:
	var s := HitRecord.state_of(p)
	if p.is_dashing():
		s += "+dash"
	if p.knock.active():
		s += "+knock"
	if p.hinder.active():
		s += "+hinder"
	for n in p.get_tree().get_nodes_in_group(StepGuard.GROUP):
		var ev := n as BattleEvent
		if ev and ev.lingering() and ev.data.linger_wind != Vector2.ZERO:
			s += "+wind"
	return s


func _row(p: Player, kind: String, d: float, at: Vector2, was: Vector2, z: Variant, off: Vector2 = Vector2.INF) -> Dictionary:
	if off == Vector2.INF:
		off = shown(p) - p.global_position - (_home if _home != Vector2.INF else Vector2.ZERO)
	return {"row": "jump", "kind": kind, "dist": roundi(d), "state": state_of(p), "x": roundi(at.x), "y": roundi(at.y), "zone": z,
		"note": "from=%s;hero=%s;cam=%s;off=%s;anim=%s" % [cell(was), cell(p.global_position), cell(_cam), cell(off), anim_of(p)]}


## 칸 안의 자리 (쉼표 없이).
static func cell(v: Vector2) -> String:
	return "%d:%d" % [roundi(v.x), roundi(v.y)] if v.is_finite() else "-"
