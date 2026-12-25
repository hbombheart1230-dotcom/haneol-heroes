class_name FoePairSync
extends Node
## 협공의 새 뼈대 (메인 12-26): 협공 = 적장 둘의 원래 공격의 때와 자리를 맞추는 것. 아무도 쉬지 않는다 —
## 예전 협공 (FoePairs)은 채비·외침·자리 잡기 동안 센 적 둘이 쉬어, 켠 쪽이 끈 쪽보다 덜 아팠다 (지옥 192쌍, 분당 피해 -6.3).
## 적장 ㄱ이 제 공격을 시작하면, 그 순간부터 매 틱 다른 적장들을 본다: 지금 칠 수 있고, 지금 예고를 시작하면 ㄱ이 친 gap초 뒤에 떨어지는 제 공격이
## 있으면 그것을 시작한다 (ㄴ). 그런 적장이 없으면 협공은 그냥 없다 — 기다리게 하지 않는다. 난이도는 gap과 ㄴ의 겨눔 (FoePairSyncData).
## 예고 길이와 피해는 원래 공격 그대로. 걸어 나갈 자리가 없으면 (FoePairRoom) late초 늦춰 한 번 더 보고, 그래도 없으면 안 한다.
## 생성기의 자식 노드 하나. 난수 없음.

const NODE_NAME := "FoePairSync"
const PATH := "res://data/pairs/sync.tres"
const TIED := &"foe_pair_sync"  # ㄴ에게: 지금 예고는 때를 맞춘 것 (적장 차례의 시계 늦추기·졸병 함께 치기에서 뺌)

static var _table: FoePairSyncData
static var sim_on := false  # 재기용 (HH_AP_PAIR_SYNC=1)

var data: FoePairSyncData = table()
var sp: EnemySpawner
var first: Enemy
var second: Enemy
var calm := false  # 첫 전장의 보통: 한 판에 calm_times번
## 셈: lead ㄱ이 시작 · go 맞춤 · hit ㄴ이 맞힘 · late 늦춰서 맞춤 · 못 맞춘 까닭 = alone 혼자 · busy 다 바쁨 · far 닿거나 때가 맞는 공격 없음 · room 걸을 자리 없음 · cut 예고가 끊김.
## trap = ㄴ의 예고가 뜬 순간, 떠 있는 모든 예고 (졸병까지)를 두고 걸어 나갈 길이 없던 수.
var counts := {"lead": 0, "go": 0, "hit": 0, "late": 0, "alone": 0, "busy": 0, "far": 0, "room": 0, "cut": 0, "trap": 0}
var _now := 0.0
var _serials := {}
var _since := {}  # 짝 → 마지막으로 맞춘 때
var _strikes := 0
var _extra := 0.0
var _hit_in := INF  # ㄱ이 칠 때까지 (지났으면 음수)
var _why := "alone"
var _strikes_b := 0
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
	return s != null and s.second != null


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
	if second != null:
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
		if a.state != EnemyAttack.State.WINDUP or a.windup_serial == int(_serials.get(e.get_instance_id(), -1)) or a.is_chain_hit() or not usable(a.data) \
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


## 때와 자리를 맞출 수 있는 공격인가: 바닥 도형이나 쏘기. 끌기·묶기·뛰기·부르기·제자리 표시는 아님.
static func usable(d: EnemyAttackData) -> bool:
	if d == null or d.strike_at_self or d.aim_frac < 1.0 or d.lob or (d.kind == EnemyAttackData.Kind.SLAM and d.radius <= 1.0):
		return false
	return LandingRead.fits(d) or (d.kind == EnemyAttackData.Kind.SHOOT and d.damage > 0 and d.debuff == null and d.marks == null and d.patch == null and d.reuse_after <= 0.0)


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
	var gap := _gap() + _extra
	if _hit_in + gap <= 0.2 or _reading():
		_miss(_why)
		return
	for e in _foes():
		if e == first or _now - float(_since.get(_key(first, e), -INF)) < data.every:
			continue
		if not can_strike(e):
			_note("busy")
			continue
		for d: EnemyAttackData in (e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]):
			if not usable(d):
				continue
			var start := _hit_in + gap - TellShowData.get_default().windup_for(d, e.attack.tell_level)
			if start > 0.0:
				continue
			if start < -data.slack or not _go(e, d, hero, gap):
				_note("far")
				continue
			return
		if _why == "room" and _extra <= 0.0:
			_extra = data.late
			_why = "far"
			return


## 못 맞춘 까닭은 가장 나중 문까지 간 것으로.
func _note(why: String) -> void:
	const ORDER := ["alone", "busy", "far", "room"]
	if ORDER.find(why) > ORDER.find(_why):
		_why = why


## 지금 바로 칠 수 있나 (쉬는 시간이 끝났고, 묶임·멈춤·달리기·이어치기 아님, 화면 안).
func can_strike(e: Enemy) -> bool:
	var a := e.attack
	return a.state == EnemyAttack.State.READY and not a.is_chaining() and a.cooldown_left() <= 0.0 and not e.is_stunned() and not e.is_frozen() \
		and not e.is_charging() and e.formation == null and not SpawnEntry.rising(e) and not e.has_meta(BossPilsalAnswer.STAND) and not BossHush.holds(e) \
		and FightSense.on_screen(sp, e.global_position) != 0


func _go(e: Enemy, d: EnemyAttackData, hero: Player, gap: float) -> bool:
	var a := e.attack
	if AttackSwap.blocked(a, d) or (d.kind == EnemyAttackData.Kind.CHARGE and CommanderTurn.rush_busy(e, FightSense.now())) \
			or EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
		return false
	var at := aim_at(e, hero)
	if at == Vector2.INF:
		_note("room")
		return false
	var try_a := EnemyAttack.new(d)
	LandingRead._nail(try_a, e.global_position, at)
	if e.global_position.distance_to(at) < d.min_range or not reaches(try_a, at):
		return false
	var speed := hero.move_speed * data.walk_k
	var tells: Array = [[try_a, _hit_in + gap]]
	if _hit_in > 0.0:  # ㄱ은 처음부터 보였다: 그 예고 전부 (반응 빼고)만큼 걸을 수 있었던 것으로 친다
		tells = [[first.attack, _shown()], [try_a, _shown() + gap]]
	if (_thin != Vector2.INF and FoePairRoom.inside(try_a, _thin, data.clear_px)) or not FoePairRoom.can_walk(sp, hero.global_position, speed, tells, data.clear_px):
		_note("room")
		return false
	var was := a.data
	if not AttackSwap.to(a, d):
		return false
	e.set_meta(TIED, true)
	if not a.begin_windup(e.global_position, hero):
		e.remove_meta(TIED)
		AttackSwap.restore(a, was)
		return false
	LandingRead._nail(a, e.global_position, at)
	a._was_inside = a.contains(hero.global_position)
	EnemyActions.on_windup(e)
	a.late_hold = 0.0  # 때를 맞춘 공격은 늦게 치지 않는다 (예고 길이는 그대로)
	second = e
	_strikes_b = a.strikes
	_since[_key(first, e)] = _now
	counts.go += 1
	counts.late += int(_extra > 0.0)
	counts.trap += int(not FoePairRoom.can_walk(sp, hero.global_position, speed, _all_tells(), data.clear_px))
	if not GameTime.clock.is_valid():  # 시뮬에서는 안 그린다
		for x: Enemy in [first, e]:
			HeadMark.put(x, HeadMark.Kind.PAIR, data.mark_time)
	return true


## ㄱ의 예고를 보고 걸을 수 있던 초.
func _shown() -> float:
	return maxf(_hit_in, first.attack._windup_total - data.react)


func _all_tells() -> Array:
	var out: Array = []
	for c in sp.get_children():
		var o := c as Enemy
		if o and FoePairs._alive(o) and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			out.append([o.attack, _shown() if o == first else CommanderSpacing.strike_in(o.attack)])
	return out


## 순수: 못 박은 예고가 at에 닿나 (걸어 들어가지 않는다).
static func reaches(a: EnemyAttack, at: Vector2) -> bool:
	return a.aim_origin.distance_to(at) <= a.data.trigger_range if a.is_shoot() else a.contains(at) and (a.data.kind != EnemyAttackData.Kind.SLAM or a.aim_origin.distance_to(at) <= a.data.trigger_range)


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
		counts.cut += 1
		_end()
		return
	var b := second.attack
	if b.strikes != _strikes_b:
		counts.hit += int(b.last_hit)
		_end()
	elif b.state != EnemyAttack.State.WINDUP:
		counts.cut += 1
		_end()
	elif FoePairs._alive(first) and first.attack.is_chaining():
		var f := first.attack
		f._cooldown = maxf(f._cooldown, CommanderSpacing.strike_in(b) + data.follow_after - TellShowData.get_default().windup_for(f.data, f.tell_level))


func _gap() -> float:
	return data.gaps[clampi(first.difficulty_mode, 0, data.gaps.size() - 1)]


static func _key(a: Enemy, b: Enemy) -> Vector2i:
	var x := a.get_instance_id()
	var y := b.get_instance_id()
	return Vector2i(hash(mini(x, y)), hash(maxi(x, y)))


func _miss(why: String) -> void:
	counts[why] += 1
	_end()


func _end() -> void:
	if second != null and is_instance_valid(second):
		second.remove_meta(TIED)
	first = null
	second = null
	_hit_in = INF
