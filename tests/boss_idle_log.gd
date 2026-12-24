class_name BossIdleLog
extends RefCounted
## 대장이 공격 없이 있는 틈을 까닭과 함께 적는다 (12-25, 읽기만): 진짜 판(tools/sim/ap/boss_idle_run.gd)과 시뮬(BossSim)이 같은 자를 쓴다.
##  - 틈 = 마지막 타 뒤 다음 예고까지. 5초(SAY)부터 [boss-idle] 한 줄: 길이, 그 가운데 까닭마다 초, 영웅까지 거리, 걸은 거리, 끝에 고른 공격.
##  - 까닭은 틱마다 하나 (why): 답 창·외침·무력화·기절·단계 무적은 게임이 일부러 연 때, 나머지는 공격 시작을 막는 첫 문(gate).
##    '멍함' = 일부러 연 때를 뺀 나머지 (free). 그 가운데 제자리에 선 시간(still, 초속 STEP_PX 밑)이 사람이 보는 멍함이다 —
##    멀리 달아난 영웅을 뒤쫓거나 빠졌다 다시 들어오는 것은 걷는 중이다.
##  - 같은 공격 연달아 = 이어치기가 아닌데 바로 앞과 같은 공격(이름·데이터) → [boss-same]. 종류만 같고 다른 공격이면 kind로 따로 센다.

const SAY := 5.0
const STEP_PX := 40.0
const STAGED := ["답 창", "셈", "외침", "무력화", "기절", "단계 무적", "쓰러짐 창"]

var boss: Enemy
var label := ""
var now := 0.0
var worst := 0.0       ## 가장 긴 틈 (초)
var worst_free := 0.0  ## 그 가운데 멍함이 가장 긴 것
var worst_still := 0.0 ## 그 가운데 제자리에 선 것이 가장 긴 것
var long := 0          ## 멍함이 SAY초를 넘은 수
var strikes := 0
var same := 0
var same_kind := 0
var lines: PackedStringArray = []
var _strikes := -1
var _last: EnemyAttackData
var _last_at := 0.0
var _ready := false  # 첫 예고 뒤부터 센다
var _gap := {}
var _from := 0.0
var _far := Vector2(INF, 0.0)
var _walk := 0.0
var _still := 0.0
var _pos := Vector2.ZERO


func tick(e: Enemy, p: Player, dt: float) -> void:
	now += dt
	if e == null or not is_instance_valid(e) or e.health.is_dead() or e.attack == null or p == null:
		return
	if e != boss:
		boss = e
		_strikes = e.attack.strikes
		_last = null
		_ready = false
		_pos = e.global_position
		_clear()
	var a := e.attack
	var moved := e.global_position.distance_to(_pos)
	_walk += moved
	_pos = e.global_position
	if a.strikes != _strikes:
		_strikes = a.strikes
		_struck(a.last_struck if a.last_struck else a.data, a)
	if a.state == EnemyAttack.State.WINDUP:
		_close(a)
		_ready = true
		return
	if not _ready:
		return
	var w := why(e, p)
	_gap[w] = float(_gap.get(w, 0.0)) + dt
	if not w in STAGED and moved < STEP_PX * dt:
		_still += dt
	var d := e.global_position.distance_to(p.global_position)
	_far = Vector2(minf(_far.x, d), maxf(_far.y, d))


func _clear() -> void:
	_gap = {}
	_from = now
	_far = Vector2(INF, 0.0)
	_walk = 0.0
	_still = 0.0


func _close(a: EnemyAttack) -> void:
	var all := 0.0
	var free := 0.0
	for k: String in _gap:
		all += _gap[k]
		free += 0.0 if k in STAGED else float(_gap[k])
	worst = maxf(worst, all)
	worst_free = maxf(worst_free, free)
	worst_still = maxf(worst_still, _still)
	if free >= SAY:
		long += 1
	if all >= SAY:
		var parts := PackedStringArray()
		for k: String in _gap:
			parts.append("%s %.1f" % [k, _gap[k]])
		lines.append("[boss-idle] %s %.0f초째: 틈 %.1f초, 멍함 %.1f초 (제자리 %.1f초) {%s} 거리 %.0f~%.0f, 걸음 %.0f, 광폭 %s, 다음 %s" % [label, _from, all, free, _still,
			", ".join(parts), _far.x, _far.y, _walk, BossFrenzy.on(boss), name_of(a.data)])
	_clear()


func _struck(d: EnemyAttackData, a: EnemyAttack) -> void:
	strikes += 1
	if d == null:
		return
	if _last and not a.is_chain_hit() and _last.follow_up != d:
		if _last == d or (d.move_name != "" and d.move_name == _last.move_name):
			same += 1
			lines.append("[boss-same] %s %.0f초째: %s → %s" % [label, now, name_of(_last), name_of(d)])
		elif _last.kind == d.kind:
			same_kind += 1
			lines.append("[boss-kind] %s %.0f초째 (%.1f초 만에): %s → %s" % [label, now, now - _last_at, name_of(_last), name_of(d)])
	_last = d
	_last_at = now


static func name_of(d: EnemyAttackData) -> String:
	if d == null:
		return "-"
	return "%s(%s%s)" % [d.move_name if d.move_name != "" else d.resource_name, EnemyAttackData.Kind.find_key(d.kind), " 뛰기" if d.leap else ""]


func total() -> String:
	return "[boss-idle-sum] %s %.0f초: 타 %d, 가장 긴 틈 %.1f초, 가장 긴 멍함 %.1f초, 가장 긴 제자리 %.1f초, 멍함 5초 넘음 %d번, 같은 공격 연달아 %d번, 종류만 같음 %d번" % [
		label, now, strikes, worst, worst_free, worst_still, long, same, same_kind]


## 지금 새 예고를 시작하지 못하는 까닭 하나.
static func why(e: Enemy, p: Player) -> String:
	var a := e.attack
	if BossFrenzyRoar.roaring(e):
		return "외침"
	if BossPilsalAnswer.answering(e):
		return "답 창"
	if BossBreakCheck.checking(e):
		return "셈"
	if BossBreak.broken(e):
		return "무력화"
	if e.is_stunned() or (e.reaction != null and e.reaction.is_down()):
		return "기절"
	if e.phase_invuln > 0.0:
		return "단계 무적"
	if a.state == EnemyAttack.State.RECOVER:
		return "회복"
	return gate(e, p)


## 공격 시작을 막는 첫 문 (EnemyAttackPhase.may_start 차례).
static func gate(e: Enemy, p: Player) -> String:
	var a := e.attack
	var bb := BossBigBeat.of(e)
	if bb and bb.state == BossBigBeat.State.DOWN:
		return "쓰러짐 창"
	if e.is_frozen():
		return "멈춤"
	if BossReentry.active(e):
		return "빠졌다 다시 들어옴"
	if BossFallBack.active(e):
		return "물러나 부름"
	if a.hold_left > 0.0:
		return "붙잡힘"
	if a._cooldown > 0.0:
		return "쉼"
	if not a._chained and e.global_position.distance_to(p.global_position) > a.data.trigger_range + a._walkup():
		return "거리(%s %.0f)" % [name_of(a.data), a.data.trigger_range]
	if not EnemyLeap.can_start(a.data):
		return "뛰기 상한"
	if a.start_check.is_valid() and not bool(a.start_check.call(e.global_position)):
		return "화면밖·내닫기"
	if TellUnderUi.banner_holding():
		return "글 띠"
	if SetPieceHush.holding():
		return "아군 고요"
	if not a._chained and a.hush_hold.is_valid() and bool(a.hush_hold.call()):
		return "고요"
	if not a._chained and a.big_defer.is_valid() and bool(a.big_defer.call()):
		return "미루기"
	if not a.data.bypass_cap and EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
		return "동시 상한"
	return "없음"
