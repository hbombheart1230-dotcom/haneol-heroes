extends "res://tools/sim/ap/stages_run.gd"
## 기마 무게 (37) 전/후: 물결 판(진짜 게임)에서 말 탄 적이 건 공격·돌진·맞힌 수와 살아 있던 초를 센다. 환경은 stages_run 그대로. 읽기만.
## 줄: [rider] <전장> seed <씨앗> <적 id> lived 초 attacks 예고 charges 돌진 hits 맞힘 charge_hits 돌진으로 맞힘

var _seen := {}  ## 적 → [예고 번호, 그 공격에서 이미 맞힘]
var _sum := {}  ## id → [초, 예고, 돌진, 맞힘, 돌진 맞힘]


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if not r.has("_rider"):
		_flush()
		r["_rider"] = true
	super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing() or m.is_choosing():
		return
	for e: Enemy in bot.enemies():
		if e.data == null or e.attack == null or e.attack.data == null or not String(e.data.id).contains("rider"):
			continue
		var a := e.attack
		var s: Array = _sum.get_or_add("%s seed %d %s" % [_stage, _game_seed, e.data.id], [0.0, 0, 0, 0, 0])
		var rush := a.data.kind == EnemyAttackData.Kind.CHARGE
		s[0] += 1.0 / 60.0
		var k: Array = _seen.get_or_add(e.get_instance_id(), [a.windup_serial if a.state == EnemyAttack.State.READY else -1, false])
		if a.state == EnemyAttack.State.WINDUP and a.windup_serial != k[0]:
			k[0] = a.windup_serial
			k[1] = false
			s[1] += 1
			s[2] += int(rush)
		elif a.state == EnemyAttack.State.RECOVER and a.last_hit and not k[1] and a.windup_serial == k[0]:
			k[1] = true
			s[3] += 1
			s[4] += int(rush)


func _flush() -> void:
	for id: String in _sum:
		print("[rider] %s lived %.1f attacks %d charges %d hits %d charge_hits %d" % ([id] + _sum[id]))
	_sum = {}
	_seen = {}


func _wait(n: int) -> void:
	_flush()  # 판과 판 사이, 마지막 판 뒤
	await super(n)
