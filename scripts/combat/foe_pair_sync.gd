class_name FoePairSync
extends Node
## 협공의 새 뼈대 (메인 12-26): 협공 = 적장 둘의 원래 공격의 때와 자리를 맞추는 것. 아무도 기다리지 않는다 —
## 예전 협공 (FoePairs)은 채비·외침·자리 잡기 동안 센 적 둘이 쉬어, 켠 쪽이 끈 쪽보다 덜 아팠다 (지옥 192쌍, 분당 피해 -6.3).
## 적장 ㄱ이 제 공격을 시작하면, 그 순간부터 매 틱 다른 적장들을 본다: 지금 칠 수 있고, 지금 예고를 시작하면 ㄱ이 친 gap초 뒤에 떨어지는 제 공격이
## 있으면 그것을 시작한다 (ㄴ, 곧 끝날 쉼은 pull초까지 당겨 쓴다). 그런 적장이 없으면 협공은 그냥 없다 — 기다리게 하지 않는다. 난이도는 gap과 ㄴ의 겨눔 (FoePairSyncData).
## 예고 길이와 피해는 원래 공격 그대로. 피할 자리가 없으면 (FoePairRoom: 떠 있는 모든 예고를 걸어서) late초 늦춰 한 번 더 보고, 그래도 없으면 안 한다.
## 생성기의 자식 노드 하나. 난수 없음.

const NODE_NAME := "FoePairSync"
const PATH := "res://data/pairs/sync.tres"
const TIED := &"foe_pair_sync"  # 때를 맞춘 둘에게 서로의 번호 (둘 사이의 시계 늦추기·ㄴ과 졸병 함께 치기를 뺌)

static var _table: FoePairSyncData
static var sim_on := false  # 재기용 (HH_AP_PAIR_SYNC=1)

var data: FoePairSyncData = table()
var sp: EnemySpawner
var first: Enemy
var second: Enemy
var calm := false  # 첫 전장의 보통: 한 판에 calm_times번
## 셈: lead ㄱ이 시작 (맞추는 중이 아닐 때) = go 맞춤 + 못 맞춘 까닭 (alone 혼자 · rest 같은 짝이 막 했음 · 바쁨 = acting·off·held·cool·gap (FoePairPick.why_not) · far 닿거나 때가 맞는 공격 없음
## · room 피할 자리 없음 · chain ㄱ의 이어치기가 먼저 뜸 · cut ㄱ의 예고가 끊김). go 가운데: late 늦춰서 맞춤 · hit ㄴ이 맞힘 (쏘기는 안 셈) · lost ㄴ의 예고가 끊김
## · trap ㄴ의 예고가 뜬 순간 떠 있는 모든 예고를 두고 내닫기 한 번으로도 못 피함 · foot 걷기만으로 다 피함. pulled 쉼을 당겨 맞춤 · two 적장 둘 이상이 산 동안 (초). leap 걸을 자리는 없어 안 했지만 내닫기 한 번이면 피할 수 있었음 (자리를 본 번수, 셋은 재기에서만).
var counts := {"lead": 0, "go": 0, "alone": 0, "rest": 0, "acting": 0, "off": 0, "held": 0, "cool": 0, "gap": 0, "far": 0, "room": 0, "chain": 0, "cut": 0, "late": 0, "hit": 0, "lost": 0, "trap": 0, "foot": 0, "leap": 0, "pulled": 0, "two": 0.0}
var _now := 0.0
var _worn := {}  # 적장 → 마지막으로 제 공격 중이거나 묶여 있던 때
var _owed := {}  # 적장 → 당겨 쓴 쉼 (다음 쉼에 돌려준다)
var _serials := {}
var _since := {}  # 짝 → 마지막으로 맞춘 때
var _strikes := 0
var _extra := 0.0
var _hit_in := INF  # ㄱ이 칠 때까지 (지났으면 음수)
var _why := "alone"
var _strikes_b := 0
var tied := false  # ㄴ의 예고가 떠 있다
var _tried := {}
var _missed := {}  # 이번에 아직 준비가 안 됐던 적장
var _pull := 0.0  # 이번에 당겨 쓴 쉼 (초)
var _undo: Array = []  # ㄴ이 쥐고 있던 공격과 차례 (끊기면 되돌린다)
var _thin := Vector2.INF  # 지옥에서 비워 두는 좁은 쪽의 자리


static func table() -> FoePairSyncData:
	if _table == null:
		_table = load(PATH)
	return _table


static func on() -> bool:
	return sim_on or table().on


static func of(spawner: Node) -> FoePairSync:
	return spawner.get_node_or_null(NODE_NAME) as FoePairSync if spawner else null


static func attach(spawner: EnemySpawner) -> FoePairSync:
	var n := of(spawner)
	if n == null:
		n = FoePairSync.new()
		n.name = NODE_NAME
		n.sp = spawner
		spawner.add_child(n)
	return n


## 판이 설 때 (Main, FoePairs.begin 뒤). 조작 안내와 대장 바로에는 없다.
static func begin(m: Node) -> void:
	var p := FoePairs.of(m.spawner) if m and m.spawner else null
	if p and m.tutorial_director == null:
		attach(m.spawner).calm = p.calm


## 때를 맞춘 짝이 치는 중인가 (LandingRead: 셋째가 없게 이어 노리지 않는다).
static func busy(spawner: Node) -> bool:
	var s := of(spawner)
	return s != null and s.tied


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if not on() or FoePairs.sim_off or sp == null or sp.survival != null or (FoeHunt.on() and not FoePairs.table().in_hunt):
		return
	_now += delta
	var hero := MetaRef.valid(sp.target) as Player
	if hero == null or hero.is_dead():
		_end()
		return
	_watch(delta)
	if tied:
		_follow()
	elif first != null:
		_match(hero, delta)
	if first == null:
		_lead()
	for e in _foes():
		_serials[e.get_instance_id()] = e.attack.windup_serial


func _hunt_boss() -> bool:
	return FoeHunt.on() and FoePairs.table().hunt_bosses


func _foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for c in sp.get_children():
		var e := c as Enemy
		if e and FoePairs._alive(e) and e.attack and FoePairs.fits(e.data, _hunt_boss()) and not EnemyClones.is_decoy(e):
			out.append(e)
	return out


## 막 제 공격을 시작한 적장 (이어치기·끌기·뛰기 아님).
func _lead() -> void:
	if (calm and counts.go >= FoePairs.table().calm_times) or _reading():
		return
	for e in _foes():
		var a := e.attack
		if a.state != EnemyAttack.State.WINDUP or a.windup_serial == int(_serials.get(e.get_instance_id(), -1)) or a.is_chain_hit() or not FoePairPick.usable(a.data) \
				or (not _hunt_boss() and not BossTurns.others(e).is_empty()):
			continue
		first = e
		_strikes = a.strikes
		_extra = 0.0
		_why = "alone"
		counts.lead += 1
		return


func _reading() -> bool:
	var r := LandingRead.of(sp)
	return r != null and r.step != LandingRead.Step.IDLE


## ㄱ이 치기를 기다리는 동안 (매 틱): 지금 시작하면 때가 맞는 적장을 찾는다.
func _match(hero: Player, delta: float) -> void:
	if not is_instance_valid(first) or first.attack == null:
		_miss("cut")
		return
	var a := first.attack
	if a.strikes != _strikes:
		_hit_in = minf(_hit_in, 0.0) - delta
	elif FoePairs._alive(first) and a.state == EnemyAttack.State.WINDUP:
		_hit_in = CommanderSpacing.strike_in(a)
	else:
		_miss("cut")
		return
	if a.strikes != _strikes and a.state == EnemyAttack.State.WINDUP:  # ㄱ의 이어치기가 이미 떴다: 겹쳐 떨어지지 않게 이번은 없다
		_miss("chain")
		return
	var gap := _gap() + _extra
	if _hit_in + gap <= 0.2 or _reading():
		_miss(_why)
		return
	var hero_at := hero.global_position
	for e in _foes():
		if e == first:
			continue
		if _now - float(_since.get(_key(first, e), -INF)) < data.every:
			_note("rest")
			continue
		var id := e.get_instance_id()
		var not_yet := FoePairPick.why_not(sp, e, _of(data.pull), _now - float(_worn.get(id, -INF)), data.opening)
		if not_yet != "" or _owed.has(id):
			_note(not_yet if not_yet != "" else "cool")
			_missed[id] = true
			continue
		for d: EnemyAttackData in (e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]):
			if not FoePairPick.usable(d) or _tried.has([e, d]):
				continue
			var start := _hit_in + gap - TellShowData.get_default().windup_for(d, e.attack.tell_level) - FoePairPick.fly(d, e.global_position, hero_at)
			if start > 0.0:
				continue
			_tried[[e, d]] = true  # 한 적의 한 공격은 한 번만 본다 (늦춘 뒤 한 번 더): 자리 셈이 틱마다 되풀이되지 않게
			if start >= -data.slack and _go(e, d, hero, gap):
				return
			if start >= -data.slack or not _missed.has(id):  # 쉬다가 때를 놓친 것은 쉼 탓이지 '맞는 공격 없음'이 아니다
				_note("far")
	if _why == "room" and _extra <= 0.0:
		_extra = data.late
		_tried = {}
		_why = "far"


## 못 맞춘 까닭은 가장 나중 문까지 간 것으로.
func _note(why: String) -> void:
	const ORDER := ["alone", "rest", "off", "held", "acting", "cool", "gap", "far", "room"]
	if ORDER.find(why) > ORDER.find(_why):
		_why = why


func _go(e: Enemy, d: EnemyAttackData, hero: Player, gap: float) -> bool:
	var a := e.attack
	if not FoePairPick.open(e, d) or hero.cc_guard.rooted() or hero.cc_guard.pulling() or hero.hinder.walk_blocked():
		return false
	var at := aim_at(e, hero)
	if at == Vector2.INF:
		_note("room")
		return false
	var try_a := EnemyAttack.new(d)
	LandingRead._nail(try_a, e.global_position, at)
	try_a.fan_count = a.fan_count
	try_a.fan_deg = a.fan_deg
	if not FoePairPick.reaches(try_a, at):
		return false
	var speed := hero.move_speed * minf(data.walk_k, PlayerMove.slow_factor(hero))
	var h := hero.global_position
	var tells := _tells()
	if not FoePairRoom.can_leave(sp, h, speed, tells, data.clear_px):  # ㄱ을 걸어서 못 비킬 만큼 늦게까지 서 있었다 (ㄴ 탓이 아님): ㄴ이 칠 때까지 둘 다 비운 자리에 닿나로 본다
		for t: Array in tells:
			t[1] = _hit_in + gap if t[0] == first.attack else t[1]
	tells.append([try_a, _hit_in + gap, data.react])
	var dash := PlayerDash.reach_now(hero) if hero.dash == null or hero.dash.charges > 0 else 0.0
	var thin_shut := _thin != Vector2.INF and FoePairRoom.inside(try_a, _thin, data.clear_px)
	if thin_shut or not FoePairRoom.can_leave(sp, h, speed, tells, data.clear_px):
		counts.leap += int(GameTime.clock.is_valid() and not thin_shut and FoePairRoom.can_leave(sp, h, speed, tells, data.clear_px, dash))
		_note("room")
		return false
	var was := a.data
	var turn := a._pattern_index
	if not AttackSwap.pair(a, d):
		return false
	e.set_meta(TIED, first.get_instance_id())
	if not a.begin_windup(e.global_position, hero):
		e.remove_meta(TIED)
		AttackSwap.restore(a, was)
		return false
	LandingRead._nail(a, e.global_position, at)
	a._was_inside = a.contains(hero.global_position)
	EnemyActions.on_windup(e)
	a.late_hold = 0.0  # 때를 맞춘 공격은 늦게 치지 않는다 (예고 길이는 그대로)
	if a.patterns.has(d):
		a._pattern_index = a.patterns.find(d)  # 다음은 이 공격 뒤의 차례
	_undo = [was, turn, d]
	_pull = a._cooldown
	counts.pulled += int(_pull > 0.0)
	first.set_meta(TIED, e.get_instance_id())
	tied = true
	second = e
	_strikes_b = a.strikes
	_since[_key(first, e)] = _now
	counts.go += 1
	counts.late += int(_extra > 0.0)
	if GameTime.clock.is_valid():  # 재기에서만 (폰에서는 안 센다)
		tells = _tells()
		counts.trap += int(not FoePairRoom.can_leave(sp, h, speed, tells, data.clear_px, dash))
		counts.foot += int(FoePairRoom.can_leave(sp, h, speed, tells, data.clear_px))
	if not GameTime.clock.is_valid():  # 시뮬에서는 안 그린다
		for x: Enemy in [first, e]:
			HeadMark.put(x, HeadMark.Kind.PAIR, data.mark_time)
	return true


## 지금 떠 있는 모든 예고 (졸병·다른 적장까지), 진짜 칠 때까지 남은 초로.
func _tells() -> Array:
	var out: Array = []
	for c in sp.get_children():
		var o := c as Enemy
		if o and FoePairs._alive(o) and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			out.append([o.attack, CommanderSpacing.strike_in(o.attack), data.react if o == second else 0.0])
	return out


## ㄴ이 겨눌 자리. 지옥에서 막을 넓은 쪽·비울 좁은 쪽이 서지 않으면 INF.
func aim_at(e: Enemy, hero: Player) -> Vector2:
	_thin = Vector2.INF
	var h := hero.global_position
	var a := first.attack
	var how := data.aims[clampi(e.difficulty_mode, 0, data.aims.size() - 1)]
	if how == 0 or _hit_in <= 0.0 or not FoePairRoom.inside(a, h, data.clear_px):  # 이미 비켜났으면 선 자리
		return h
	var side := a.aim_dir.orthogonal()
	var out := [FoePairRoom.exit_px(sp, a, h, side, data.clear_px), FoePairRoom.exit_px(sp, a, h, -side, data.clear_px)]
	if how == 1:  # 피해 갈 쪽: 걷던 쪽, 서 있었으면 가까운 쪽
		var go := hero.velocity
		var right: bool = go.dot(side) > 0.0 if absf(go.dot(side)) > 40.0 else out[0] <= out[1]
		var px: float = out[0] if right else out[1]
		return h if px == INF else h + (side if right else -side) * (px + data.side_px)
	var room := [FoePairRoom.open_px(sp, h, side, data.side_look), FoePairRoom.open_px(sp, h, -side, data.side_look)]
	var wide_right: bool = room[0] > room[1] if absf(room[0] - room[1]) > 20.0 else (e.global_position - h).dot(side) > 0.0  # 같으면 ㄴ이 선 쪽을 막는다
	var wide: float = out[0] if wide_right else out[1]
	var thin: float = out[1] if wide_right else out[0]
	if wide == INF or thin == INF:
		return Vector2.INF
	var way := side if wide_right else -side
	_thin = h - way * (thin + data.clear_px)
	return h + way * (wide + data.side_px)


## ㄴ이 치는 것을 보고 끝낸다. 그동안 ㄱ의 이어치기는 ㄴ이 친 뒤로.
func _follow() -> void:
	if not FoePairs._alive(second) or second.attack == null:
		counts.lost += 1
		_end()
		return
	var b := second.attack
	if b.strikes != _strikes_b:
		counts.hit += int(b.last_hit)
		if _pull > 0.0 and data.give_back[clampi(second.difficulty_mode, 0, data.give_back.size() - 1)]:
			_owed[second.get_instance_id()] = _pull
		_end()
	elif b.state != EnemyAttack.State.WINDUP:  # 끊겼다: 제 차례의 공격으로 되돌린다
		counts.lost += 1
		if b.state == EnemyAttack.State.READY and _undo[0] != _undo[2] and AttackSwap.pair(b, _undo[0]):
			b._pattern_index = _undo[1]
		_end()
	elif FoePairs._alive(first) and first.attack.is_chaining():
		var f := first.attack
		f._cooldown = maxf(f._cooldown, CommanderSpacing.strike_in(b) + data.follow_after - TellShowData.get_default().windup_for(f.data, f.tell_level))


func _gap() -> float:
	return _of(data.gaps)


func _of(list: PackedFloat32Array) -> float:
	return list[clampi(first.difficulty_mode, 0, list.size() - 1)]


## 매 틱: 언제까지 제 공격 중이거나 묶여 있었나 (빈틈 셈), 당겨 쓴 쉼 돌려주기 (이어치기까지 끝난 뒤의 쉼에).
func _watch(delta: float) -> void:
	var foes := _foes()
	counts.two += delta if foes.size() > 1 else 0.0
	for e in foes:
		var id := e.get_instance_id()
		if e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or FoePairPick.out_of_it(e) or (e.reaction != null and e.reaction.is_staggered()):
			_worn[id] = _now
		elif _owed.has(id):
			e.attack._cooldown += float(_owed[id])
			_owed.erase(id)


static func _key(a: Enemy, b: Enemy) -> Vector2i:
	var x := a.get_instance_id()
	var y := b.get_instance_id()
	return Vector2i(hash(mini(x, y)), hash(maxi(x, y)))


func _miss(why: String) -> void:
	counts[why] += 1
	_end()


func _end() -> void:
	for e in [first, second]:
		if is_instance_valid(e):
			e.remove_meta(TIED)
	tied = false
	_tried = {}
	_missed = {}
	first = null
	second = null
	_hit_in = INF
