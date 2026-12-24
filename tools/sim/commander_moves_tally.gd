class_name CommanderMovesTally
extends RefCounted
## 적장 행동 짝 재기 (메인 12-20, astra 지표 셋): 자동 플레이 한 판에서 [cmd-moves] 줄 하나.
##   hits 영웅이 맞은 수 · cmd 적장(정예·중장·대장)에게 · rehit1 앞 맞음 1초 안에 또 맞음 · empty 내닫기 칸 0에 맞음 (cmd_empty 적장에게)
##   evaded 적장 공격을 안 맞음 (친 뒤 0.15초 안에 그 적장에게 안 맞음) · countered 그 뒤 1.5초 안에 그 적장 체력이 줄음
##   acts 적장 행동 수 (CommanderMovesActs.counts, 스위치 새로일 때만).
##   close 적장이 영웅 칼 안에 있은 초 (가운데끼리 ≤ 영웅 melee_range) · touch 몸 닿을 듯 (몸+몸+30px) · close_win 붙은 채 시작한 예고 수 · win 적장 예고 수 (12-21 '붙어서 안 침')
##   block 칼 안 초를 상태별로 (frozen·stun·down·stag·air·windup·recover), 쉬는(READY) 초는 처음 막힌 문별로 (cool·hold·range·leap·check·beat·cap·volley·hush·defer·free=칠 수 있음)
## 게임 코드는 읽기만 (영웅 체력 신호·물리 틀 신호에 스스로 붙는다).

const HIT_WINDOW := 0.15
const COUNTER_WINDOW := 1.5
const REHIT := 1.0

var _tree: SceneTree
var _p: Player
var _step: Callable
var hits := 0
var cmd := 0
var rehit1 := 0
var empty := 0
var cmd_empty := 0
var evaded := 0
var countered := 0
var _last_hit := -INF
var close_s := 0.0
## 대장 (우두머리): 쉬는 중 걸은 거리·초, 싸운 초, 예고 수 (12-21 '대장 빠르기 안 바뀜').
var boss_walk := 0.0
var boss_walk_s := 0.0
var boss_s := 0.0
var boss_win := 0
var _boss_pos := {}
## 필살(큰 박자) 시작 수 (WAIT → 시작, 12-21 대장 목록 '필살 주기').
var boss_pilsal := 0
var _bb_state := {}
## 광폭 뒤 몫 (12-22 광폭 전/후 간격·걷기): 싸움 초·예고 시작·걸은 거리·걸은 초. 광폭 전 = 전체 − 이것.
var fz := {"s": 0.0, "win": 0, "walk": 0.0, "walk_s": 0.0}
## 대장 체력 몫 (12-22 와키 싸움 길이): 최대 체력·영웅이 깎은 양, 못 깎는 초 (무적·막는 방패·먼 데 > FAR px)·무력화 초, 졸개 수 (틱 평균).
const FAR := 500.0
var bhp := {"max": 0, "dealt": 0, "invuln": 0.0, "guard": 0.0, "far": 0.0, "broken": 0.0, "adds": 0.0, "mult": 0.0, "broken_dealt": 0, "breaks": 0, "sweeps": 0}
var _bhp_last := {}
## 대장 한 틱마다 하는 일 (state_of + 쉬는 중이면 막힌 문, 그 밖 'dash' 따라붙는 내닫기) 초.
var boss_block := {}
var touch_s := 0.0
var close_win := 0
var win := 0
var block := {}
## 적 → 지난 windup_serial.
var _serial := {}
## 적 → 지난 strikes 수.
var _strikes := {}
## [적, 친 시각, 체력, 맞힘] — 판정 기다림.
var _pending: Array = []
## [적, 피한 시각, 체력] — 반격 기다림.
var _watch: Array = []


static func begin(tree: SceneTree, p: Player) -> CommanderMovesTally:
	var t := CommanderMovesTally.new()
	t._tree = tree
	t._p = p
	CommanderMovesActs.reset()
	p.health.damaged.connect(t._on_damaged)
	t._step = t._tick
	tree.physics_frame.connect(t._step)
	return t


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied <= 0:
		return
	var now := FightSense.now()
	hits += 1
	if now - _last_hit <= REHIT:
		rehit1 += 1
	_last_hit = now
	var no_dash := _p.dash != null and _p.dash.charges <= 0
	empty += int(no_dash)
	var src := HitLog.cur as Enemy
	if src and is_instance_valid(src) and CommanderMoves.tier_of(src) != CommanderMoves.Tier.NONE:
		cmd += 1
		cmd_empty += int(no_dash)
		for w in _pending:
			if w[0] == src:
				w[3] = true


func _tick() -> void:
	var now := FightSense.now()
	for n in _tree.get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.attack == null or e.health == null or e.health.is_dead() or CommanderMoves.tier_of(e) == CommanderMoves.Tier.NONE:
			continue
		if e.data.is_boss:
			_boss(e)  # _close보다 먼저 (예고 번호를 _close가 적는다)
		_close(e)
		var s := int(e.attack.strikes)
		if _strikes.has(e) and s > int(_strikes[e]):
			_pending.append([e, now, e.health.current, false])
		_strikes[e] = s
	var keep: Array = []
	for w in _pending:
		if now - float(w[1]) < HIT_WINDOW:
			keep.append(w)
		elif not bool(w[3]) and is_instance_valid(w[0]):
			evaded += 1
			_watch.append([w[0], now, (w[0] as Enemy).health.current])
	_pending = keep
	var still: Array = []
	for w in _watch:
		if not is_instance_valid(w[0]):
			continue
		if (w[0] as Enemy).health.current < int(w[2]):
			countered += 1
		elif now - float(w[1]) < COUNTER_WINDOW:
			still.append(w)
	_watch = still


## 대장 걸음·박자 셈: 예고·회복이 아닐 때 한 틱에 옮긴 거리 (밀림 포함, 순간이동 같은 큰 뜀은 뺌).
func _boss(e: Enemy) -> void:
	boss_s += 1.0 / 60.0
	_hp(e)
	var hot := e.has_meta(BossFrame.RETURNED)  # 광폭 무적이 끝나 빨라진 뒤
	if hot:
		fz["s"] = float(fz["s"]) + 1.0 / 60.0
	var k := state_of(e)
	if k == "" and BossChaseDash.velocity_of(e) != Vector2.INF:
		k = "dash"
	if k == "":
		k = blocker(e.attack, e.global_position, _p) if e.attack.state == EnemyAttack.State.READY else "?"
	boss_block[k] = float(boss_block.get(k, 0.0)) + 1.0 / 60.0
	var pos := e.global_position
	if _boss_pos.has(e) and not e.attack.is_busy():
		var step := pos.distance_to(_boss_pos[e])
		if step < 30.0:
			boss_walk += step
			boss_walk_s += 1.0 / 60.0
			if hot:
				fz["walk"] = float(fz["walk"]) + step
				fz["walk_s"] = float(fz["walk_s"]) + 1.0 / 60.0
	_boss_pos[e] = pos
	var bb := BossBigBeat.of(e)
	if bb:
		if int(_bb_state.get(e, BossBigBeat.State.WAIT)) == BossBigBeat.State.WAIT and bb.state != BossBigBeat.State.WAIT:
			boss_pilsal += 1
		_bb_state[e] = bb.state
	if _serial.has(e) and int(e.attack.windup_serial) > int(_serial[e]):
		boss_win += 1
		if hot:
			fz["win"] = int(fz["win"]) + 1


## 대장 체력 몫 한 틱.
var _fb_prev := false
var _php := -1


func _hp(e: Enemy) -> void:
	var t := 1.0 / 60.0
	var pl := e.target as Player  # 도화선 폭발(FuseBlast)로 맞은 피해: hit이 켜지는 틱의 영웅 체력 줄어듦 (12-22 소다)
	if pl and pl.health:
		var fb := e.get_meta(FuseBlast.META) as FuseBlast if e.has_meta(FuseBlast.META) else null
		var on := fb != null and is_instance_valid(fb) and fb.hit
		if on and not _fb_prev:
			bhp["blasts"] = int(bhp.get("blasts", 0)) + 1
			bhp["blast_dmg"] = int(bhp.get("blast_dmg", 0)) + maxi(_php - pl.health.current, 0)
		_fb_prev = on
		_php = pl.health.current
	bhp["max"] = maxi(int(bhp["max"]), e.health.max)
	var cur := e.health.current
	if _bhp_last.has(e) and cur < int(_bhp_last[e]):
		bhp["dealt"] = int(bhp["dealt"]) + int(_bhp_last[e]) - cur
		if BossBreak.broken(e):
			bhp["broken_dealt"] = int(bhp["broken_dealt"]) + int(_bhp_last[e]) - cur
	bhp["breaks"] = int(e.get_meta(BossBreak.COUNT, 0))
	bhp["sweeps"] = int(e.get_meta(&"flag_sweep_count", 0))
	if e.has_meta(&"frenzy_roll_line"):  # 광폭 시점 무작위: 이 판의 시점 (FrenzyRoll.LINE)
		bhp["line"] = float(e.get_meta(&"frenzy_roll_line"))
	bhp["frenzy"] = BossFrenzy.on(e)  # BossFlagSweep.COUNT (없는 가지에서도 돌게 이름으로)
	_bhp_last[e] = cur
	if e.phase_invuln > 0.0 or not e.health.damageable:
		bhp["invuln"] = float(bhp["invuln"]) + t
	elif GuardIcon.guarding(e):
		bhp["guard"] = float(bhp["guard"]) + t
	elif e.global_position.distance_to(_p.global_position) > FAR:
		bhp["far"] = float(bhp["far"]) + t
	if BossBreak.broken(e):
		bhp["broken"] = float(bhp["broken"]) + t
	bhp["adds"] = float(bhp["adds"]) + t * maxf(_tree.get_nodes_in_group(Enemy.GROUP).size() - 1, 0)
	bhp["mult"] = float(bhp["mult"]) + t * e.damage_mult()


## 붙음 셈 (한 틱 = 1/60초 게임 시간).
func _close(e: Enemy) -> void:
	var a := e.attack
	var dist := e.global_position.distance_to(_p.global_position)
	var reach := CommanderMovesActs.hero_reach(_p)
	var near := dist <= (reach if reach > 0.0 else 90.0)  # 영웅 칼이 닿는 거리 (AutoAttack: 가운데끼리 ≤ melee_range)
	touch_s += (1.0 / 60.0) if dist <= e.body_radius * e.size_mult + _p.body_radius + 30.0 else 0.0  # 몸이 닿을 듯 (한 걸음 안)
	var ws := int(a.windup_serial)
	if _serial.has(e) and ws > int(_serial[e]):
		win += 1
		close_win += int(near)
	_serial[e] = ws
	if not near:
		return
	close_s += 1.0 / 60.0
	var k := state_of(e)
	if k == "" and a.state == EnemyAttack.State.READY:
		k = blocker(a, e.global_position, _p)
	block[k] = snappedf(float(block.get(k, 0.0)) + 1.0 / 60.0, 0.01)


## 칼 안에서 적이 무엇을 하나 (멈춤·기절·넘어짐·경직·뜸·예고·회복; 쉬는 중이면 "" → blocker).
static func state_of(e: Enemy) -> String:
	if e._freeze_left > 0.0:
		return "frozen"
	if e.is_stunned():
		return "stun"
	if e.reaction and e.reaction.is_down():
		return "down"
	if e.reaction and e.reaction.is_staggered():
		return "stag"
	if e.launch and e.launch.active():
		return "air"
	if e.attack.state == EnemyAttack.State.WINDUP:
		return "windup"
	if e.attack.state == EnemyAttack.State.RECOVER:
		return "recover"
	return ""


## 쉬는 적 공격이 지금 시작 못 하는 첫 까닭 (EnemyAttackPhase.may_start·gates_open 순서 그대로, 읽기만).
static func blocker(a: EnemyAttack, pos: Vector2, p: Player) -> String:
	if a._cooldown > 0.0:
		return "cool"
	if a.hold_left > 0.0:
		return "hold"
	if not a._chained and pos.distance_to(p.global_position) > a.data.trigger_range + a._walkup():
		return "range"
	if not EnemyLeap.can_start(a.data):
		return "leap"
	if a.start_check.is_valid() and not bool(a.start_check.call(pos)):
		return "check"
	if not a._chained and a.beat_hold.is_valid() and bool(a.beat_hold.call()):
		return "beat"
	if not a.data.bypass_cap and not (EnemyAttack.volley_room() if a.data.volley else EnemyAttack.active_windups + WindupReserve.slots() < EnemyAttack.max_concurrent):
		return "cap"
	if a.data.volley and not a.first_shot_free and not EnemyBrain.volley_open(a.ai, EnemyAttack.now_sec()):
		return "volley"
	if not a._chained and a.hush_hold.is_valid() and bool(a.hush_hold.call()):
		return "hush"
	if not a._chained and a.big_defer.is_valid() and bool(a.big_defer.call()):
		return "defer"
	return "free"


func finish(label: String, miss: float, s: int) -> void:
	if _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.disconnect(_step)
	if is_instance_valid(_p) and _p.health.damaged.is_connected(_on_damaged):
		_p.health.damaged.disconnect(_on_damaged)
	print("[cmd-moves] %s miss %.2f seed %d on %s hits %d cmd %d rehit1 %d empty %d cmd_empty %d evaded %d countered %d acts %s close %.1f touch %.1f win %d close_win %d block %s engage %s boss_s %.1f boss_walk_v %.1f boss_win %d boss_block %s boss_pilsal %d boss_fz %s boss_hp %s" % [
		label, miss, s, "true", hits, cmd, rehit1, empty, cmd_empty, evaded, countered, JSON.stringify(CommanderMovesActs.counts), close_s, touch_s, win, close_win, JSON.stringify(block), JSON.stringify(CommanderEngage.counts), boss_s, boss_walk / maxf(boss_walk_s, 0.001), boss_win, JSON.stringify(boss_block), boss_pilsal, JSON.stringify(_fz_line()), JSON.stringify(bhp)])


## boss_fz 줄: 광폭 뒤 몫 + 전체 걸은 초 (광폭 전 걷기 = (전체 걸음 − 뒤 걸음) / (전체 걸은 초 − 뒤 걸은 초)).
func _fz_line() -> Dictionary:
	var d := fz.duplicate()
	d["all_walk"] = boss_walk
	d["all_walk_s"] = boss_walk_s
	return d
