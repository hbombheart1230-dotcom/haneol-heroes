class_name TellTurn
extends RefCounted
## 예고 차례 하나로 (사용자 12-28 "아직도 중장들 너무 뭉치고 공격이 겹쳐"): 적장이 아닌 큰 몸(무사·중장·방패)과 졸병이 새 예고를 언제 시작하나. 값은 TellTurnData.
## 까닭: 적장 차례(CommanderTurn)는 정예·중간 우두머리만 받아 무사·중장이 빠졌고, 졸병 차례(GruntTurns.beat)는 시작을 0.05초 벌릴 뿐이라 치는 때·자리가 겹쳤다.
##   때: 치는 순간이 앞뒤 침과 beat초 벌어진다. 자리: 새 도형이 이미 뜬 도형과 겹치면 앞 것이 칠 즈음까지 기다린다. 수: 큰 몸 big_cap, 졸병 grunt_cap.
##   큰 몸은 졸병을 기다리지 않고 (한순간 겹침만 피함), 졸병은 모두를 기다린다. 먼저 기다린 적이 먼저, 오래 기다렸으면 풀어 준다.
##   협공은 그대로: 대형 일제·북 박자·함성 돌격·짝 공격은 이 문을 지나지 않고 바로 시작한다 (joining = 문을 지나는 협공). 그동안 다른 졸병은 쉰다.
## 이어치기 다음 타도 기다리지 않는다 (EnemyAttackPhase.gates_open).

const PATH := "res://data/combat/tell_turn.tres"
## 저 혼자 시작한 예고의 번호 (없거나 다르면 협공으로 시작한 예고) · 문을 지난 시각.
const PASS := &"tell_turn_pass"
const PASS_AT := &"tell_turn_pass_at"

static var override: TellTurnData = null
static var _data: TellTurnData = null
## 협공으로 함께 시작하는 중 (CommanderBeat.join, SmartMoves SYNC): 문을 묻지 않는다.
static var joining := false
## 적 번호 → [기다리기 시작한 시각, 마지막으로 물은 시각, 큰 몸인가].
static var _asks := {}
static var _tells: Array[Enemy] = []
static var _key := []


static func data() -> TellTurnData:
	if override:
		return override
	if _data == null:
		_data = load(PATH) as TellTurnData
		if OS.get_environment("HH_BIG_TURN") == "0" and _data:
			_data = _data.duplicate() as TellTurnData
			_data.on = false  # 시뮬 짝 '전' (12-28 전 규칙 그대로)
	return _data


static func reset() -> void:
	_asks = {}
	_tells = []
	_key = []
	joining = false
	ShotTurns.reset()


## 새 예고를 미뤄야 하나 (EnemySetup hush_hold).
static func holds(e: Enemy) -> bool:
	var d := data()
	if joining or not d.on or e.formation != null or e.attack == null or e.data == null or e.data.is_boss or not e.is_inside_tree():
		return false
	if e.attack.data.volley:
		return false  # 일제 사격 졸병은 제 박자 (VolleyBeat 0.25초 창)로: 여기서 미루면 창이 닫혀 영영 못 쏜다 (독립 검토)
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return false
	var now := FightSense.now()
	if PocketGuard.must_come(e):
		return true  # 화면 밖이라 아직 못 쏘는 졸병은 차례를 묻지도 적지도 않는다: 안에 있는 적을 기다리게 하지 않게 (12-29 검토)
	if ShotTurns.takes(e, d):  # 대형 밖에서 쏘는 졸병: 같은 쪽 셋까지 함께, 다음 묶음은 쉼 뒤에
		var say := ShotTurns.ask(e, p, d, now)
		if say == ShotTurns.Say.JOIN and (_pact(e) or _wait(e, p, false, 0.0, d, now, true)):  # 면제는 같은 묶음끼리만: 다른 공격과의 간격·예고 수는 그대로 지킨다 (12-29)
			say = ShotTurns.Say.HOLD
		if say == ShotTurns.Say.HOLD:
			ShotTurns.wait(e, now)
			return true
		if say == ShotTurns.Say.JOIN:
			e.set_meta(PASS_AT, now)
			return false
	var id := e.get_instance_id()
	var big := CommanderSpacing.is_big(e)
	var ask: Array = _asks.get(id, [now, now, big])
	if now - float(ask[1]) > 0.3 or now < float(ask[1]):
		ask = [now, now, big]
	ask[1] = now
	_asks[id] = ask
	if _wait(e, p, big, now - float(ask[0]), d, now):
		return true
	_asks.erase(id)
	e.set_meta(PASS_AT, now)
	return false


## 예고가 막 떴다 (CommanderBeat.on_windup, 모든 시작 길): 방금 이 문을 지났으면 저 혼자 친 것.
static func started(e: Enemy) -> void:
	var passed := e.has_meta(PASS_AT) and absf(FightSense.now() - float(e.get_meta(PASS_AT))) < 0.03
	ShotTurns.started(e, passed)
	if passed:
		lone(e)


## 지금 예고는 협공이 아니다 (밀려났다 되찌르는 졸병 하나처럼 이 문 밖에서 시작한 홀로 공격도).
static func lone(e: Enemy) -> void:
	e.set_meta(PASS, e.attack.windup_serial)


## 다른 협공 (대형 일제·북·적장과 함께)이 떠 있나: 그동안은 쏘기 묶음에 끼어들지 않는다.
static func _pact(e: Enemy) -> bool:
	return tells(e.get_tree()).any(func(o: Enemy) -> bool: return is_instance_valid(o) and o != e and o.attack and o.attack.state == EnemyAttack.State.WINDUP and together(o))


static func _wait(e: Enemy, p: Player, big: bool, waited: float, d: TellTurnData, now: float, joins := false) -> bool:  # joins = 막 뜬 쏘기 묶음에 드는 중
	var mode := e.difficulty_mode
	var chief := CommanderSpacing.spaces(e)
	if chief:
		waited = maxf(waited, CommanderTurn._waited(e))  # 적장 차례에서 기다린 몫도 함께 (두 번 이어 기다리지 않게)
	if big and not chief and BossRanks.crowd_wait(e):
		return true
	var long := waited > d.at(d.big_wait if big else d.grunt_wait, mode)
	var mine := CommanderSpacing.strike_in_new(e.attack)
	var same := 0
	for o in tells(e.get_tree()):
		if o == e or not is_instance_valid(o) or o.attack == null or o.attack.state != EnemyAttack.State.WINDUP:
			continue
		if joins and ShotTurns.mate(o):
			continue  # 함께 쏘는 묶음은 하나로 친다
		if chief and CommanderSpacing.spaces(o):
			continue  # 적장끼리는 CommanderTurn
		var theirs := CommanderSpacing.strike_in(o.attack)
		var o_big := CommanderSpacing.is_big(o)
		if long or (big and not o_big):  # 내닫기 끝 내려치기 (ShotTurns.landing)는 0.3초 안에만 치므로 졸병 도형을 기다리지 않는다
			if CommanderSpacing.clashes(mine, theirs, d.clash) or (not long and ShotTurns.landing != e and waited < d.at(d.big_over_wait, mode) and _covers(e, p, o, d.at(d.place_left, mode))):
				return true
			continue
		if not big and together(o) and mine - theirs < d.at(d.joint_gap, mode):
			return true  # 협공이 떠 있는 동안 저 혼자 치는 졸병은 쉰다: 협공이 떨어진 뒤에 칠 것만 미리 예고한다
		if CommanderSpacing.clashes(mine, theirs, d.at(d.big_beat if big and o_big else d.grunt_beat, mode)):
			return true
		if _covers(e, p, o, d.at(d.place_left, mode)):
			return true
		same += int(o_big == big and not o.data.is_boss)
	return not long and (same >= d.cap(big, mode) or (not joins and _senior(e.get_instance_id(), big, now, waited, d)))


## 지금 시작하면 o의 도형과 겹치고, o가 칠 때까지 left초 넘게 남았나 (쏘기는 바닥 도형이 아니다).
static func _covers(e: Enemy, p: Player, o: Enemy, left: float) -> bool:
	return CommanderSpacing.strike_in(o.attack) > left and not e.attack.is_shoot() and not o.attack.is_shoot() and CommanderTurn.overlaps(e, p, o.attack)


const BOSS_ASK := &"tell_turn_boss"  # [기다리기 시작한 때, 마지막으로 물은 때]


## 대장이 다른 큰 몸의 도형 위에 새 예고를 얹지 않게 잠깐 미룬다 (EnemyAttack.big_defer, 다른 문이 다 열렸을 때만). 많아야 boss_wait초.
## 광폭 (숨죽임 없음, BossHush.defer와 같은 조건)과 지옥의 앞세운 기술이 곧 버려질 때는 미루지 않는다.
static func boss_waits(e: Enemy) -> bool:
	var d := data()
	var p := MetaRef.valid(e.target) as Player
	if not d.on or joining or d.boss_wait <= 0.0 or p == null or e.attack == null or not e.is_inside_tree():
		return false
	var cb := CommanderBasic.of(e)
	if DrawnMoveDue.running_out(e.attack) or (cb and cb.data.frenzy_trash_free and cb.frenzy()):
		return false
	var now := FightSense.now()
	var ask: Array = e.get_meta(BOSS_ASK, [now, now])
	if now - float(ask[1]) > 0.3 or now < float(ask[1]):
		ask = [now, now]
	for o in tells(e.get_tree()):
		if o != e and is_instance_valid(o) and o.attack and o.attack.state == EnemyAttack.State.WINDUP and CommanderSpacing.gives_way(o) and _covers(e, p, o, d.boss_left):
			e.set_meta(BOSS_ASK, [ask[0], now])  # 다 기다렸어도 남겨 둔다: 같은 때 묻는 다른 기술 (DrawnMoveDue)이 처음부터 다시 기다리지 않게
			return now - float(ask[0]) < d.boss_wait
	e.remove_meta(BOSS_ASK)
	return false


## 같은 급에서 더 오래 기다린 적이 있나 (지금도 묻고 있는).
static func _senior(id: int, big: bool, now: float, waited: float, d: TellTurnData) -> bool:
	for k: int in _asks.keys():
		var a: Array = _asks[k]
		if now - float(a[1]) > 0.1 or now < float(a[1]):
			if now - float(a[1]) > 3.0 or now < float(a[1]):
				_asks.erase(k)
			continue
		if k != id and bool(a[2]) == big and now - float(a[0]) > waited + d.senior:
			return true
	return false


## 협공으로 시작한 졸병 예고인가 (대형 일제·북 박자·함성 돌격·짝 공격): 이 문을 지나지 않고 떴다. 이어치기 다음 타는 아니다.
static func together(o: Enemy) -> bool:
	return not CommanderSpacing.is_big(o) and not (o.attack.data.volley and o.formation == null) and not o.attack.is_chain_hit() and int(o.get_meta(PASS, -1)) != o.attack.windup_serial


## 지금 예고 중인 적들 (같은 틱에 누가 시작하거나 끝나면 다시 센다).
static func tells(tree: SceneTree) -> Array[Enemy]:
	var key := [Engine.get_physics_frames(), EnemyAttack.windups_started, EnemyAttack.active_windups, EnemySteer.roster, FightSense.now()]
	if key != _key:
		_key = key
		_tells = []
		for x in EnemySteer.peers(tree):
			if is_instance_valid(x) and x is Enemy and (x as Enemy).attack and (x as Enemy).attack.state == EnemyAttack.State.WINDUP:
				_tells.append(x)
	return _tells


## 차례를 기다리는 중인가 (지금도 묻고 있다).
static func waiting(e: Enemy) -> bool:
	var a: Array = _asks.get(e.get_instance_id(), [])
	return (not a.is_empty() and FightSense.now() - float(a[1]) < 0.1) or ShotTurns.waiting(e, FightSense.now())


## 걸음의 끝 (적장이 아닌 적, CommanderMoves.tick): 기다리는 동안 영웅 둘레를 옆으로 돌고, 큰 몸은 그려진 몸이 겹치지 않게 벌어진다.
static func step(e: Enemy, chase: Vector2) -> Vector2:
	var d := data()
	var p := MetaRef.valid(e.target) as Player
	if not d.on or p == null or e.formation != null or e.move_speed <= 1.0:
		return chase
	var speed := e.move_speed * e.speed_scale()
	var v := BossRanks.step(e, p, chase, speed) if CommanderSpacing.is_big(e) and not _guarding(e) else chase
	if v == chase and waiting(e) and chase.length() < speed * 0.5 and not _guarding(e):
		v += side_of(e, p) * speed * d.wait_step
	return CommanderFormation.part(e, v, p, speed) if CommanderSpacing.is_big(e) else BossRanks.make_way(e, v, speed)


## 겨누는 아군 앞에 방패로 서 있나 (SHIELD_FRONT): 그 자리를 비우지 않는다.
static func _guarding(e: Enemy) -> bool:
	return EnemyTraits.active(e).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.SHIELD_FRONT and EnemyTraits._aiming_ally(e, t) != null)


## 도는 쪽: 가장 가까운 다른 큰 몸에게서 멀어지는 쪽, 없으면 씨앗.
static func side_of(e: Enemy, p: Player) -> Vector2:
	var out := (e.global_position - p.global_position).normalized().orthogonal()
	var near: Enemy = null
	for o in CommanderFormation.bodies:
		if is_instance_valid(o) and o != e and (near == null or o.global_position.distance_squared_to(e.global_position) < near.global_position.distance_squared_to(e.global_position)):
			near = o
	var side := 1.0 if e._seed_id() % 2 == 0 else -1.0
	if near and near.global_position.distance_to(e.global_position) < 260.0:
		side = 1.0 if out.dot(e.global_position - near.global_position) >= 0.0 else -1.0
	return out * side
