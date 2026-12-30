class_name ChiefPace
extends RefCounted
## 물결마다 큰 적이 얼마나 치고 얼마나 노나 (메인 12-29, player_panel.md 50절). 한 판에 [chief-pace] 줄 하나, 게임은 읽기만 (난수도 안 쓴다).
## 물결 → 급 (elite 정예 · mid 중장 · boss 대장 · big 무사·중장병·방패처럼 안 밀리는 졸병) → 칸:
##   s 화면 안에 산 채로 있은 초 (적마다 더함) · n 친 수 · win 시작한 예고 수 · out 화면 밖 초
##   idle 노는 초: 화면 안에서 쉬는 때(READY)이고 따로 하는 일(기절·내닫기 등)이 없음 · cool 그 가운데 제 쉼이 아직 남은 초 (나머지는 쉼이 끝났는데 안 치는 초)
##   쉼이 끝났는데 안 치는 초는 둘로: far 고른 공격이 안 닿는 거리 · gate 닿는데 차례·협공·동시 수 따위에 막힘 (어느 문인지는 문을 물으면 게임이 바뀌어 안 본다)
## 물결 → all: on 정예·중장이 하나라도 화면 안인 초 · quiet 그 가운데 아무 정예·중장도 예고 중이 아닌 초

const EVERY := 2

var waves := {}
var _p: Player
var _n := 0
var _serial := {}
var _strikes := {}


static func begin(p: Player) -> ChiefPace:
	var t := ChiefPace.new()
	t._p = p
	p.get_tree().physics_frame.connect(t._tick)
	return t


## 급 이름 (재지 않는 졸병은 빈 글).
static func tier(e: Enemy) -> String:
	match CommanderMoves.tier_of(e):
		CommanderMoves.Tier.ELITE:
			return "elite"
		CommanderMoves.Tier.MID:
			return "mid"
		CommanderMoves.Tier.BOSS:
			return "boss"
	return "big" if e.data != null and e.data.super_armor else ""


static func blank() -> Dictionary:
	return {"s": 0.0, "n": 0, "win": 0, "out": 0.0, "idle": 0.0, "cool": 0.0, "far": 0.0, "gate": 0.0}


func _wave() -> String:
	for o: Node in _p.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):  # 중장도 이 무리에 드니 진짜 대장만 (넷째 물결이 대장전으로 적히던 것)
		if (o as Enemy) != null and (o as Enemy).data != null and (o as Enemy).data.is_boss:
			return "boss"
	var sp := _p.get_parent().get_node_or_null("EnemySpawner") as EnemySpawner
	return "w%d" % (sp.waves.index + 1) if sp and sp.waves else "-"


func _tick() -> void:
	_n += 1
	if _n % EVERY != 0 or not is_instance_valid(_p) or not _p.is_inside_tree():
		return
	var dt := EVERY / 60.0
	var w: Dictionary = waves.get_or_add(_wave(), {"all": {"on": 0.0, "quiet": 0.0}})
	var half := _half()
	var chiefs := 0
	var telling := false
	for o: Node in _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e == null or e.attack == null or e.health == null or e.health.is_dead() or EnemyLeap.is_hidden(e) or e.has_meta(SpawnEntry.RISE_META):
			continue
		var k := tier(e)
		if k == "":
			continue
		var a := e.attack
		var id := e.get_instance_id()
		var c: Dictionary = w.get_or_add(k, blank())
		c["n"] += maxi(a.strikes - int(_strikes.get(id, a.strikes)), 0)
		c["win"] += maxi(a.windup_serial - int(_serial.get(id, a.windup_serial)), 0)
		_strikes[id] = a.strikes
		_serial[id] = a.windup_serial
		var off := (e.global_position - _p.global_position).abs()
		if off.x > half.x or off.y > half.y:
			c["out"] += dt
			continue
		c["s"] += dt
		if k in ["elite", "mid"]:
			chiefs += 1
			telling = telling or a.state == EnemyAttack.State.WINDUP
		if a.state == EnemyAttack.State.READY and CommanderMovesTally.state_of(e) == "":
			c["idle"] += dt
			if a.cooldown_left() > 0.0:
				c["cool"] += dt
			elif not a._chained and e.global_position.distance_to(_p.global_position) > a.data.trigger_range + a._walkup():
				c["far"] += dt
			else:
				c["gate"] += dt
	if chiefs > 0:
		w["all"]["on"] += dt
		w["all"]["quiet"] += 0.0 if telling else dt


func _half() -> Vector2:
	var cam := _p.get_viewport().get_camera_2d()
	return _p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)


func finish(label: String, miss: float, sd: int) -> void:
	if is_instance_valid(_p) and _p.is_inside_tree() and _p.get_tree().physics_frame.is_connected(_tick):
		_p.get_tree().physics_frame.disconnect(_tick)
	for w: Dictionary in waves.values():
		for c: Dictionary in w.values():
			for x: String in c:
				c[x] = snappedf(float(c[x]), 0.01)
	print("[chief-pace] %s miss %.2f seed %d %s" % [label, miss, sd, JSON.stringify(waves)])
