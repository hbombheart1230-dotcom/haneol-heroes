class_name TellPairTally
extends RefCounted
## 바닥 예고끼리 겹친 시간을 짝마다 재기 (메인 12-30 '예고가 서로 겹치는 것 줄이기'). 게임은 읽기만.
## 겹침 = 화면 안 두 예고 도형이 작은 쪽 넓이의 SHARE 넘게 포개짐. 사격은 바닥 도형이 아니라 줄이라 빼고, 대형 하나의 일제는 예고 하나로 친다.
## 급: B 대장 · R 기마 중장 · M 중장 (boss_feel) · E 정예 · H 무사·방패 (super_armor) · G 졸병 · F 대형
## 한 판에 때(w1~ 물결 · boss)마다 [tell-pair] 한 줄 (JSON, 초):
##   t 모두 · tell 바닥 예고가 하나라도 뜬 초 · ov 한 짝이라도 겹친 초 · hero 겹친 둘이 다 영웅을 덮은 초
##   pair 짝마다 겹친 초 · hpair 그 가운데 영웅 위 · who 적 이름 짝마다 겹친 초
##   why 겹침이 시작된 수를 까닭으로: 짝/늦게 뜬 쪽이 이어치기(c)·새 예고(n)/치는 사이 0.3초 단위 칸
##   st 급마다 시작한 예고 · hit 급마다 친 수

const EVERY := 3
const CELL := 24.0
const SHARE := 0.1

var _tree: SceneTree
var _p: Player
var _big: BigCrowdTally
var _n := 0
var _serial := {}
var _strikes := {}
var _born := {}  # 적 번호 → 이번 예고가 뜬 틱
var _met := {}
var _cells := {}
var sits := {}


static func begin(tree: SceneTree, p: Player, big: BigCrowdTally) -> TellPairTally:
	var t := TellPairTally.new()
	t._tree = tree
	t._p = p
	t._big = big
	tree.physics_frame.connect(t._tick)
	return t


static func tier(e: Enemy) -> String:
	if e.data.is_boss:
		return "B"
	if e.data.boss_feel != null:
		return "R" if e.data.stance else "M"
	if e.data.is_elite:
		return "E"
	if e.formation:
		return "F"
	return "H" if e.data.super_armor else "G"


func _sit() -> Dictionary:
	_big._sit()  # 때 이름은 BigCrowdTally와 같게
	var boss := EnemySteer.peers(_tree).any(func(x: Variant) -> bool: return is_instance_valid(x) and x is Enemy and x.data and x.data.is_boss)
	var k := "boss" if boss else "w%d" % _big._wave
	if not sits.has(k):
		sits[k] = {"t": 0.0, "tell": 0.0, "ov": 0.0, "hero": 0.0, "pair": {}, "hpair": {}, "who": {}, "why": {}, "st": {}, "hit": {}}
	return sits[k]


func _tick() -> void:
	if not is_instance_valid(_p) or _tree.paused:
		return
	_n += 1
	var s := _sit()
	var tells: Array[Enemy] = []
	var half := _big._half()
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or not _big._live(e):
			continue
		var id := e.get_instance_id()
		var a := e.attack
		var kind := tier(e)
		if a.strikes > int(_strikes.get(id, a.strikes)):
			_add(s["hit"], kind, 1)
		_strikes[id] = a.strikes
		if a.state != EnemyAttack.State.WINDUP:
			continue
		if int(_serial.get(id, -1)) != a.windup_serial:
			_serial[id] = a.windup_serial
			_born[id] = _n
			_add(s["st"], kind, 1)
		var off := (e.global_position - _p.global_position).abs()
		if not a.is_shoot() and off.x <= half.x and off.y <= half.y:
			tells.append(e)
	if _n % EVERY != 0:
		return
	var dt := EVERY / 60.0
	s["t"] += dt
	if tells.is_empty():
		_cells.clear()
		return
	s["tell"] += dt
	_pairs(s, tells, dt)


func _pairs(s: Dictionary, tells: Array[Enemy], dt: float) -> void:
	var seen := {}
	var over := false
	var on_hero := false
	for i in tells.size():
		for j in range(i + 1, tells.size()):
			var x := tells[i]
			var y := tells[j]
			if x.formation and x.formation == y.formation:
				continue
			if share_of(_shape(x), _shape(y)) < SHARE:
				continue
			over = true
			var two := [tier(x), tier(y)]
			two.sort()
			var key := "%s%s" % two
			var hero := x.attack.contains(_p.global_position) and y.attack.contains(_p.global_position)
			on_hero = on_hero or hero
			if not seen.has(key):
				seen[key] = false
				_add(s["pair"], key, dt)
			if hero and not seen[key]:
				seen[key] = true
				_add(s["hpair"], key, dt)
			var ids := [String(x.data.id), String(y.data.id)]
			ids.sort()
			_add(s["who"], "%s+%s" % ids, dt)
			_first(s, x, y, key)
	s["ov"] += dt if over else 0.0
	s["hero"] += dt if on_hero else 0.0


## 이 두 예고가 처음 겹친 순간: 늦게 뜬 쪽이 누구이고 둘이 치는 때가 얼마나 벌어졌나.
func _first(s: Dictionary, x: Enemy, y: Enemy, key: String) -> void:
	var met := "%d.%d.%d.%d" % [x.get_instance_id(), x.attack.windup_serial, y.get_instance_id(), y.attack.windup_serial]
	if _met.has(met):
		return
	_met[met] = true
	var late := x if int(_born.get(x.get_instance_id(), 0)) > int(_born.get(y.get_instance_id(), 0)) else y
	var gap := absf(CommanderSpacing.strike_in(x.attack) - CommanderSpacing.strike_in(y.attack))
	_add(s["why"], "%s/%s%s/%d" % [key, tier(late), "c" if late.attack.is_chain_hit() else "n", mini(int(gap / 0.3), 5)], 1)


## 예고 도형이 덮는 칸 (CELL px). 겨눔이 안 바뀌면 다시 쓴다.
func _shape(e: Enemy) -> Dictionary:
	var a := e.attack
	var at := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var key := [a.windup_serial, (at / 6.0).round(), snappedf(a.aim_dir.angle(), 0.03)]
	var was: Array = _cells.get(e.get_instance_id(), [])
	if not was.is_empty() and was[0] == key:
		return was[1]
	var out := cells_of(a, at)
	_cells[e.get_instance_id()] = [key, out]
	return out


static func cells_of(a: EnemyAttack, at: Vector2) -> Dictionary:
	var d := a.data
	var band := d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST]
	var far := d.length + d.width + absf(d.band_ahead) if band else d.radius
	var lo := ((at - Vector2.ONE * far) / CELL).floor()
	var hi := ((at + Vector2.ONE * far) / CELL).ceil()
	var out := {}
	for gx in range(int(lo.x), int(hi.x) + 1):
		for gy in range(int(lo.y), int(hi.y) + 1):
			if a.contains(Vector2(gx, gy) * CELL):
				out[Vector2i(gx, gy)] = true
	return out


## 순수: 겹친 칸 ÷ 작은 쪽 칸.
static func share_of(x: Dictionary, y: Dictionary) -> float:
	var small := x if x.size() <= y.size() else y
	var large := y if x.size() <= y.size() else x
	if small.is_empty():
		return 0.0
	var both := 0
	for c: Vector2i in small:
		both += int(large.has(c))
	return float(both) / small.size()


static func _add(d: Dictionary, k: String, v: float) -> void:
	d[k] = snappedf(float(d.get(k, 0.0)) + v, 0.01)


func finish(label: String, sd: int) -> void:
	if _tree.physics_frame.is_connected(_tick):
		_tree.physics_frame.disconnect(_tick)
	for k: String in sits:
		for x: String in ["t", "tell", "ov", "hero"]:
			sits[k][x] = snappedf(sits[k][x], 0.01)
		print("[tell-pair] %s %s seed %d %s" % [label, k, sd, JSON.stringify(sits[k])])
