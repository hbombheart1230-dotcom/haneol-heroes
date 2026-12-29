extends "res://tools/shots/store_ap.gd"
## 광고 결투 장면 (12-29 콘티: 두꺼비 혀 · 얼음 거인 발 구르기): 대장이 정한 공격 하나를 하고, 영웅은 정해진 때에 내달아 피한 뒤 되받아친다.
## 게임 판정·피해·빠르기는 그대로. 정하는 것은 셋뿐: 대장이 고를 공격, 영웅의 손놀림(걷기·내닫기·기술 누르는 때), 시작할 때의 대장 체력.
## 인자는 store_ap과 같음 (<출력> boss|frenzy <초> <나온 뒤 몇 초>). env: HH_DUEL=frog|ice, HH_DUEL_TAKE=1..3, HH_SHOT_BUILD
## 기록: [duel] 줄의 초 = clip.mp4의 초

enum Step { PLACE, WAIT, DODGE, ANSWER, AFTER }

## attack: 대장 공격 이름, dist: 대장 아래로 이만큼 떨어져 섬(px), away: 옆으로 내달을 때 섞는 앞뒤 (- = 대장 쪽으로 비스듬히, + = 대장 반대쪽), back: 되받아치러 다가가는 거리
const PLANS := {
	"frog": {"attack": "read_pull", "dist": [330.0, 300.0, 350.0], "away": -0.6, "back": 230.0, "charge": false, "hp": [0.8, 0.8, 0.8]},
	"ice": {"attack": "giant_stomp", "dist": [180.0, 195.0, 180.0], "away": 0.7, "back": 250.0, "charge": true, "hp": [0.25, 0.25, 0.03]},
}
const LEAD := [0.27, 0.34, 0.22]  ## 공격이 닿기 몇 초 전에 내닫나 (찍을 때마다)
const SIDE := [1.0, -1.0, -1.0]
const FINGER := 7

var _plan: Dictionary = PLANS.get(OS.get_environment("HH_DUEL"), {})
var _take := clampi(int(OS.get_environment("HH_DUEL_TAKE")), 1, 3) - 1
var _step := Step.PLACE
var _st := 0.0  # 이 걸음에 들어온 뒤 초
var _tap := 0.0
var _grip := -1.0  # 기 모으는 남은 초 (-1 = 안 모음)
var _hp0 := 0
var _placing := false  # 찍기 전, 자리 잡는 중
var _tries := 0
var _ok_t := 0.0  # 찍어도 되는 상태로 지난 초


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if not (_rec or _placing) or _done:
		var w := _boss(m) if m.spawner.boss_spawned_once else null
		if w and (_mode != "frenzy" or BossFrenzy.on(w)):  # 찍기 전에 쓰러지거나 체력 문턱의 필살로 넘어가지 않게
			w.health.current = maxi(w.health.current, int(w.health.max * (0.25 if _mode == "frenzy" else 0.8)))
		super(m, bot, zh, tally, tap, miss, r)
		return
	_marks.watch(m.player, bot.caster)
	bot._t = _wall_ms() / 1000.0
	var b := _boss(m)
	if b == null or paused or not m.state.is_playing() or m.is_choosing():
		return
	_st += 1.0 / 60.0
	if _step < Step.ANSWER and (_guarded(b) or BossBigBeat.gathering(b) or b.has_meta(BossFrame.GROGGY)):
		_again("필살·외침이 끼어듦")
		return
	_duel(m, m.player, b, bot.caster, bot._t)


## 어긋난 찍기를 버리고 처음부터 (봇이 다시 싸우다가 때가 되면 자리부터). 여덟 번까지.
func _again(why: String) -> void:
	_tries += 1
	print("[duel] 다시 %d: %s" % [_tries, why])
	if _tries > 8:
		return
	_rec = false
	_placing = false
	_ok_t = 0.0
	_n = 0
	_grip = -1.0
	_csv = PackedStringArray([StoreMarks.HEAD])
	_snd.clear()
	_step = Step.PLACE
	_st = 0.0


## 찍기 시작: 등장·광폭 외침·변신·필살이 다 지나고 대장이 맞을 수 있는 때부터.
func _start(m: Node) -> void:
	var b := _boss(m)
	if b == null or _guarded(b) or b.has_meta(BossFrenzy.PENDING) or BossBigBeat.gathering(b) or b.has_meta(BossFrame.GROGGY):
		_ok_t = 0.0
		return
	if bool(_plan.charge) and not GiantForm.grown(b):
		_ok_t = 0.0
		return
	_ok_t += 1.0 / 60.0
	if _ok_t >= 1.5 and not _placing:
		_placing = true
		_step = Step.PLACE
		_st = 0.0


func _go(s: Step, note: String) -> void:
	_step = s
	_st = 0.0
	print("[duel] %.2f %s" % [_n * _every / _fps, note])


func _duel(m: Node, p: Player, b: Enemy, c: SkillCaster, now: float) -> void:
	var to: Vector2 = b.global_position - p.global_position
	var a := b.attack
	match _step:
		Step.PLACE:
			var want: float = _plan.dist[_take]
			b.health.current = maxi(int(b.health.max * float(_plan.hp[_take])), 1)
			c._cd[SkillCaster.Slot.CHARGE] = 0.0
			if a.state == EnemyAttack.State.READY and not a.is_chaining():
				a.hold(0.15)
			var goal: Vector2 = b.global_position + Vector2(0, want) - p.global_position
			p.set_move_input(goal / 40.0 if goal.length() > 8.0 else Vector2.ZERO)
			if (goal.length() < 16.0 and _st > 0.8 or _st > 6.0) and a.state == EnemyAttack.State.READY and not a.is_chaining():
				p.set_move_input(Vector2.ZERO)
				_only(b)
				a.hold(1.4)  # 앞 여유
				if not _rec:
					super._start(m)
				_go(Step.WAIT, "자리 잡음 dist %.0f 치우침 %.0f" % [to.length(), to.x])
		Step.WAIT:
			p.set_move_input(Vector2.ZERO)
			if a.state == EnemyAttack.State.WINDUP and a.strike_left() <= float(LEAD[_take]):
				var side := to.normalized().orthogonal() * float(SIDE[_take])
				var dir := (side - to.normalized() * float(_plan.away)).normalized()
				var ok := p.request_dash(dir)
				_go(Step.DODGE, "내닫기 %s 공격 %s 닿기까지 %.2f" % [ok, a.data.resource_name, a.strike_left()])
			elif _st > 5.0 or a.data and a.data.resource_name != str(_plan.attack):
				_again("공격이 안 나옴 상태 %d 공격 %s" % [a.state, a.data.resource_name if a.data else ""])
		Step.DODGE:
			if a.state != EnemyAttack.State.WINDUP and not p.is_dashing():
				if not c.is_counter_open():
					_again("못 피함")
					return
				a.hold(2.0)  # 되받아치는 동안 이어 치지 않게 (공격 뒤 빈틈)
				_hp0 = b.health.current
				_go(Step.ANSWER, "피한 뒤: 대장 상태 %d 반격 열림 %s 영웅 체력 %d dist %.0f" % [a.state, c.is_counter_open(), p.health.current, to.length()])
		Step.ANSWER:
			_answer(p, b, c, to, now)
		Step.AFTER:
			_tap -= 1.0 / 60.0
			p.set_move_input(to.normalized() if to.length() > 150.0 else Vector2.ZERO)
			if _tap <= 0.0 and to.length() < 240.0:
				_tap = BossSim.TAP_GAP
				c.combo_tap()
	if _step >= Step.ANSWER and b.health.current < _hp0:
		print("[duel] %.2f 대장 체력 %d -> %d" % [_n * _every / _fps, _hp0, b.health.current])
		_hp0 = b.health.current


## 되받아치기: 사임당 = 피하면 열리는 반격, 광개토 = 꾹 눌러 모았다가 낙뢰 (손가락 제스처 그대로).
func _answer(p: Player, b: Enemy, c: SkillCaster, to: Vector2, now: float) -> void:
	if _grip >= 0.0:
		_grip -= 1.0 / 60.0
		c.gesture_move(FINGER, Vector2.ZERO, now)
		_face(p, c, to)
		if _grip < 0.0:
			var slot := c.gesture_up(FINGER, now)
			_go(Step.AFTER, "기 모으기를 뗌 -> %d dist %.0f" % [slot, to.length()])
			_tap = 1.2
		return
	if to.length() > float(_plan.back) and _st < 0.7:
		p.set_move_input(to.normalized())
		return
	p.set_move_input(Vector2.ZERO)
	p.facing = to.normalized()
	if bool(_plan.charge):
		if c.gesture_down(FINGER, Vector2.ZERO, now):
			_grip = c.kit.full_charge_time + 0.05 - SimCharge.OLD_THRESHOLD + c.input.threshold()
			print("[duel] %.2f 기 모으기 %.2f초" % [_n * _every / _fps, _grip])
		return
	if not c.is_counter_open():
		_go(Step.AFTER, "반격이 안 열림")
		return
	_face(p, c, to)
	c.cast(SkillCaster.Slot.COUNTER)
	_go(Step.AFTER, "반격 dist %.0f" % to.length())
	_tap = 0.9


func _face(p: Player, c: SkillCaster, to: Vector2) -> void:
	p.facing = to.normalized()
	c.aim.active = true
	c.aim.dir = p.facing


## 대장이 제 공격들 가운데 정한 하나만 고르게 (공격 자료는 그대로).
func _only(b: Enemy) -> void:
	for x: EnemyAttackData in b.attack.patterns:
		if x and x.resource_name == str(_plan.attack):
			b.attack.used_at.clear()
			b.attack.patterns = [x]
			b.attack._pattern_index = 0
			b.attack.data = x
			b.attack._cooldown = 0.0
			b.attack.hold_left = 0.0
			print("[duel] 공격 %s 예고 %.2f 반지름 %.0f 길이 %.0f 폭 %.0f" % [x.move_name, x.windup, x.radius, x.length, x.width])
			return
	push_error("[duel] 공격 없음 %s: %s" % [_plan.attack, str(b.attack.patterns.map(func(x: EnemyAttackData) -> String: return x.resource_name if x else "-"))])
