class_name CommanderMovesTally
extends RefCounted
## 적장 행동 짝 재기 (메인 12-20, astra 지표 셋): 자동 플레이 한 판에서 [cmd-moves] 줄 하나.
##   hits 영웅이 맞은 수 · cmd 적장(정예·중장·대장)에게 · rehit1 앞 맞음 1초 안에 또 맞음 · empty 내닫기 칸 0에 맞음 (cmd_empty 적장에게)
##   evaded 적장 공격을 안 맞음 (친 뒤 0.15초 안에 그 적장에게 안 맞음) · countered 그 뒤 1.5초 안에 그 적장 체력이 줄음
##   acts 적장 행동 수 (CommanderMovesActs.counts, 스위치 새로일 때만).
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


func finish(label: String, miss: float, s: int) -> void:
	if _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.disconnect(_step)
	if is_instance_valid(_p) and _p.health.damaged.is_connected(_on_damaged):
		_p.health.damaged.disconnect(_on_damaged)
	print("[cmd-moves] %s miss %.2f seed %d on %s hits %d cmd %d rehit1 %d empty %d cmd_empty %d evaded %d countered %d acts %s" % [
		label, miss, s, str(CommanderMoves.on()), hits, cmd, rehit1, empty, cmd_empty, evaded, countered, JSON.stringify(CommanderMovesActs.counts)])
