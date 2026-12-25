class_name BossBigBeat
extends RefCounted
## 우두머리 큰 박자 진행 (BigBeatData, BossStaging이 붙이고 매 물리 틱 tick). 한 우두머리에 하나.
##   WAIT: 시계(every, 첫 번은 first)가 준다 (단계 전환 무적 동안은 멈춤).
##   RUN : 시계가 차고 우두머리가 쉬는 틈(준비·이어치기 아님·단계 넘김 대기 아님·광폭 외침 아님·기절 아님)이면
##         다음 공격을 큰 기술로 바꿔 끼우고(AttackSwap 문) 외침 한 박자 → 사슬 끝까지.
##   DOWN: 사슬이 끝나면 down_time초 쓰러짐 창 (BossReel 휘청).
## 틀이 걸린 우두머리 (BossFrame): 시계 대신 필살 시계(BossPilsalClock, 체력 줄·되풀이)가 걸어 두고, 외침 대신
## 무력화 체크(BossBreakCheck, check_time초)를 한다 — 그 안에 깨면 finish_now로 곧장 쓰러짐 창.
## RUN·DOWN 동안 active() — BossHush가 다른 적의 새 예고를 멈추고, BossCalls가 부르기 차례를 미룬다 ('하나만' 규칙: 동시 위험 예고 2종 이하).

enum State { WAIT, RUN, DOWN, FIGHT }

const META := &"boss_big_beat"
## 바꿔 끼운 큰 기술을 다른 바꿔 끼우기(버릇 읽기·광폭 밀고 당기기 등)가 덮지 못하게 EnemyAttack에 거는 표시 (AttackSwap.to가 본다).
const LOCK := &"big_beat_lock"
## 우두머리에 쌓는 횟수 (시뮬·시험 기록): 시작한 큰 박자, 끝나 쓰러짐 창이 열린 수.
const COUNT := &"big_beats"
const DOWNS := &"big_beat_downs"

var data: BigBeatData
var base: BigBeatData  # 자료의 큰 박자 (data는 이번 필살의 것: 섞은 필살이면 PilsalMix가 고른다)
var boss: Enemy
var state: State = State.WAIT
## 다음 큰 박자까지 (WAIT) / 쓰러짐 창 남은 시간 (DOWN).
var left: float = INF
## 시계가 찬 뒤 시작을 기다린 시간 (WAIT·RUN 시작 전).
var waited: float = 0.0
var _serial: int = 0
var _started: bool = false
## 이번 필살 한 번의 번호 (RUN을 시작할 때의 예고 번호, BossFairGate 상한 시계가 본다).
func serial() -> int:
	return _serial

## 따라붙는 내닫기가 바쁜지 (BossStaging.chase.busy, 없으면 비움).
var chase_busy: Callable
## 사슬을 시작한 뒤 지난 시간 (RUN, max_run 상한).
var run_t: float = 0.0
## 이번 외침 길이 (무력화 체크면 더 길다).
var _cue: float = 0.0
## 필살 시계 (틀이 걸린 우두머리만, 없으면 every초 시계).
var clock: BossPilsalClock
var _fight_until: float = 0.0
var _gap_serial := -1
var _strikes := -1  # 마지막으로 본 친 횟수
var _half_hits := 0  # 평소 공격 = 2, 목록 밖 공격(밀쳐내기 등) = 1 (둘이면 하나로 셈)
var _last_wind := false  # 마지막 타의 예고가 떴나
var _landed := false  # 이번 필살의 마지막 타를 쳤나 (못 치고 휘청하면 필살이 끊긴 것)


static func attach(e: Enemy, d: BigBeatData) -> BossBigBeat:
	if e == null or d == null or d.attack == null or d.every <= 0.0:
		return null
	var b := BossBigBeat.new()
	b.data = d
	b.base = d
	b.boss = e
	b.left = d.first if d.first >= 0.0 else d.every
	var f := BossFrame.of(e)
	if f:
		b.clock = BossPilsalClock.new(f.pilsal_lines, f.pilsal_repeat, f.pilsal_frenzy_line)
		b.clock.frenzy_repeat = f.pilsal_frenzy_repeat
		b.clock.min_gap = f.pilsal_min_gap
		b.clock.frenzy_hold = f.pilsal_frenzy_hold
		b.left = 0.0
	e.set_meta(META, b)
	return b


static func of(e: Enemy) -> BossBigBeat:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):
		return null
	return e.get_meta(META) as BossBigBeat


## 우두머리 e가 큰 박자 중인가 (외침부터 쓰러짐 창 끝까지).
static func active(e: Enemy) -> bool:
	var b := of(e)
	return b != null and b.state != State.WAIT


## 필살을 끊으면 안 되는 동안인가: 답 창(기 모으기)부터 사슬 끝까지. 단계 넘김(BossPhases)과 광폭 갈아 끼우기(BossFrenzy)가 이동안 미룬다
## (12-23: 창 0.2초에 66%를 넘으면 답을 못 본 채 접히고, 다시 걸린 필살은 답이 없었음).
static func running(e: Enemy) -> bool:
	var b := of(e)
	return b != null and (b.state == State.RUN or b.state == State.FIGHT)


## 광폭이 기다리는 필살인가: 기 모으기부터 사슬 끝까지. 싸우며 기다리는 긴 창(와키 군기 20초, FIGHT)은 아님 — 50%에서
## 켜질 광폭이 20초나 늦어지므로, 거기선 광폭이 창을 접는다 (tick, 다시 걸지 않아 못 막는 칼도 없음).
static func gathering(e: Enemy) -> bool:
	var b := of(e)
	return b != null and b.state == State.RUN


## 미룬 단계 넘김은 필살이 끝난 뒤, 그 필살을 풀어 얻은 그로기까지 지난 뒤에.
static func holds_back(e: Enemy) -> bool:
	return running(e) or (e != null and is_instance_valid(e) and e.has_meta(BossFrame.GROGGY))


## 큰 기술 예고가 실제로 시작됐나 (외침만 하고 접힌 것은 아님 — 고정 거대형 물때 뒤집기).
static func started(e: Enemy) -> bool:
	var b := of(e)
	return b != null and ((b.state == State.RUN and b._started) or b.state == State.DOWN)


## d가 이 큰 박자 사슬 안의 공격인가.
func in_chain(d: EnemyAttackData) -> bool:
	var x := data.attack
	for i in 8:
		if x == null:
			return false
		if x == d:
			return true
		x = x.follow_up
	return false


## 시계가 찬 뒤 큰 기술을 시작해도 되는 틈인가 (순수 조건, 시험용으로 따로).
static func can_arm(a: EnemyAttack, pending_phase: bool, roaring: bool, stunned: bool, chasing: bool) -> bool:
	return a != null and a.state == EnemyAttack.State.READY and not a.is_chaining() and not pending_phase \
		and not roaring and not stunned and not chasing


## 평소 공격(지금 공격 목록)을 하나 쳤나 센다. 필살 사슬은 안 셈.
func _count_hits(a: EnemyAttack) -> void:
	if a.strikes != _strikes:
		if _strikes >= 0 and state != State.RUN:
			_half_hits += 2 if a.patterns.has(a.last_struck) else 1
		_strikes = a.strikes


func tick(delta: float) -> void:
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() or boss.attack == null:
		return
	var a := boss.attack
	if clock and not clock.in_frenzy and BossFrenzy.on(boss) and not boss.has_meta(BossFrenzy.PENDING):  # 외침과 같이 (미룬 동안 15% 아래로 깎여도 절정이 먼저 걸리지 않게)
		clock.enter_frenzy()  # 광폭 = 쉼 없는 몰아치기 (12-22): 필살은 광폭 끝 무렵 한 번 (pilsal_frenzy_line)
		if clock.in_frenzy and (state == State.FIGHT or (state == State.RUN and not _started)):
			_abort(a, true)  # 광폭 전에 연 답 창은 접는다 (와키 군기처럼 싸우며 기다리던 창이 광폭 뒤 다시 걸리던 것, Codex 23)
			return
	if clock and boss.phase_invuln <= 0.0:
		_count_hits(a)
		clock.tick(float(boss.health.current) / maxf(boss.health.max, 1), delta, floori(_half_hits / 2.0))
	match state:
		State.WAIT:
			if boss.phase_invuln > 0.0:
				return
			left -= delta
			if left > 0.0:
				return
			if clock:  # 틀: 걸린 필살이 있으면 틈이 날 때까지 (접지 않음)
				if clock.ready() and _can_start(a):
					_arm(a)
				elif clock.ready():
					BossFlag.plant_for_pilsal(boss)  # 와키: 군기가 없어 막혔으면 군기부터 꽂고 필살로 (12-23)
				return
			waited = -left  # 시계가 찬 뒤 지난 시간
			if waited > data.max_wait:
				_skip()
			elif _can_start(a):
				_arm(a)
		State.RUN:
			if not _started:
				if boss.has_meta(Brace.PUNISH):  # 체크 셈 동안 털기 (BossCheckWindows): 필살 시작이 아님
					_serial = a.windup_serial
					return
				if a.windup_serial != _serial:
					_started = true
					run_t = 0.0
					_plant_head()
				elif a.data != data.start_attack() or a.state != EnemyAttack.State.READY:  # 단계 넘김·광폭이 공격 목록을 갈아 끼움 / 끊김
					_abort(a, false)
					return
				else:
					if not SetPieceHush.holding():  # 아군 장면의 고요 동안은 못 치는 것이 당연하다: 달아난 것으로 세지 않음 (12-24)
						waited += delta
					if waited > _cue + data.max_wait:  # 화면 밖 등으로 못 시작
						_abort(a, true, true)
					return
			run_t += delta
			_note_last(a)
			if a.state == EnemyAttack.State.READY and not a.is_chaining():
				_finish(a)
			elif run_t > data.max_run and a.state == EnemyAttack.State.READY:  # 다음 단계를 못 시작한 채 너무 오래
				_finish(a)
		State.FIGHT:
			if EnemyAttack.now_sec() < _fight_until:
				_stretch_gap(a)
				return
			if EnemyAttack.now_sec() > _fight_until + 6.0:  # 계속 못 돌아옴 (기절 등): 접고 반드시 맞는 타는 늦게라도
				_abort(a, false)
			elif a.state == EnemyAttack.State.READY and not a.is_chaining() and not boss.is_stunned():
				_resume(a)
		State.DOWN:
			left -= delta
			if left <= 0.0:
				state = State.WAIT
				left = 0.0 if clock else data.every
				waited = 0.0


## 지금 큰 기술을 시작해도 되나 (쉬는 틈·화면 안·그로기 뒤 쉼 아님).
func _can_start(a: EnemyAttack) -> bool:
	return can_arm(a, boss.has_meta(BossPhases.PENDING), BossFrenzyRoar.roaring(boss), boss.is_stunned(),
			chase_busy.is_valid() and bool(chase_busy.call())) \
		and (not a.start_check.is_valid() or bool(a.start_check.call(boss.global_position))) \
		and not BossFlag.pilsal_blocked(boss) \
		and not BossFrame.resting(boss) \
		and not BossFarWind.blowing(boss) \
		and PilsalQuiet.ready_to_open(boss)
	# 그로기 뒤 쉼 (한 번 치기 전): 셈이 안 깎이니 필살을 미룸 — 보이는 셈은 모두 깰 수 있게 (메인 12-14). 조용해지기 기다림(갈다합)은 맨 끝: 다른 까닭으로 못 걸 땐 졸병을 세우지 않음


func _arm(a: EnemyAttack) -> void:
	data = PilsalMix.pick(boss, base)
	var first := data.start_attack()
	a.set_meta(LOCK, first)
	if not AttackSwap.to(a, first):  # 바로 전과 같은 종류: 다음 공격 뒤에 다시
		a.remove_meta(LOCK)
		return
	state = State.RUN
	_serial = a.windup_serial
	_started = false
	_last_wind = false
	_landed = false
	waited = 0.0
	boss.set_meta(COUNT, int(boss.get_meta(COUNT, 0)) + 1)
	if clock:
		clock.take()
	BossChaseDash.interrupt(boss)
	_cue = maxf(data.cue, BossBreakCheck.start(boss, data.label))  # 틀: 무력화 체크 (없으면 0)
	_cue = maxf(_cue, BossPilsalAnswer.start(boss, data.label))  # 틀: 우두머리마다 제 답 (12-17, 없으면 0)
	PilsalMix.begin(boss, _cue)  # 문제 없는 필살의 몸짓 (12-25)
	if not BossBreakCheck.checking(boss) and not BossPilsalAnswer.answering(boss) and not PilsalBodyGold.on(boss):  # 셈 없는 틀 (와키 아주 빠름): 외침 글만 — 이름이 안 뜨던 것 (12-14)
		BigBeatCueView.shout(boss, data.label)
	var ad := BossPilsalAnswer.data_of(boss)
	if ad and ad.fight_while_open and BossPilsalAnswer.answering(boss) and _cue > ad.fight_tail + 0.5:
		_fight(a, ad)  # 창 동안 평소 공격, 끝 무렵에 필살 첫 칸
	elif _cue > 0.0:
		a.hold_cue(_cue)
		if data.cue_anim != &"":
			EnemySprite.show_pose(boss, data.cue_anim, _cue)
	var fb := Feedback.instance
	if fb:
		if not BigMoment.fire(PilsalMix.arm_sound(boss)):
			fb.play(&"gugak_kill", 0.0)  # 북 (파일이 있을 때만)
		fb.add_trauma(fb.feel.poise_trauma * 0.5)
		if fb.fx and data.label != "" and not PilsalTell.plain(boss):  # 그냥 필살은 이름을 외치지 않는다 (12-24)
			fb.fx.add_label(boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 2.4), data.label, Ink.SEAL)


## 답 창 동안 싸우기 (PilsalAnswerData.fight_while_open): 끼운 필살 첫 칸을 평소 고르기로 되돌리고, 창 끝 fight_tail초 전까지 FIGHT.
func _fight(a: EnemyAttack, ad: PilsalAnswerData) -> void:
	a.remove_meta(LOCK)
	if not a.patterns.is_empty():
		AttackSwap.restore(a, a.pick_next(INF))
	_fight_until = EnemyAttack.now_sec() + _cue - ad.fight_tail
	_cue = ad.fight_tail
	state = State.FIGHT


## 창 동안 싸움: 공격 하나 끝날 때마다 다음 공격까지 쉼을 fight_gap_mult배 (한 공격에 한 번).
func _stretch_gap(a: EnemyAttack) -> void:
	var ad := BossPilsalAnswer.data_of(boss)
	if ad == null or ad.fight_gap_mult <= 1.0 or a.state == EnemyAttack.State.READY or a.windup_serial == _gap_serial:
		return
	if a.state == EnemyAttack.State.RECOVER and a._cooldown > 0.0:
		a._cooldown *= ad.fight_gap_mult
		_gap_serial = a.windup_serial


## FIGHT 끝: 필살 첫 칸을 다시 끼우고 남은 fight_tail초 기를 모은다 (RUN과 같은 흐름).
func _resume(a: EnemyAttack) -> void:
	var first := data.start_attack()
	a.set_meta(LOCK, first)
	if not AttackSwap.to(a, first):
		a.remove_meta(LOCK)
		return  # 바로 전과 같은 종류: 다음 틀에 다시
	state = State.RUN
	_serial = a.windup_serial
	_started = false
	waited = 0.0
	a.hold_cue(_cue)
	if data.cue_anim != &"":
		EnemySprite.show_pose(boss, data.cue_anim, _cue)


## 무력화 체크 성공 (BossBreakCheck): 필살을 접고 쓰러짐 창으로.
func finish_now() -> void:
	if boss and boss.attack:
		_finish(boss.attack)


func _note_last(a: EnemyAttack) -> void:
	if a.data.follow_up == null and in_chain(a.data):
		_last_wind = _last_wind or a.state == EnemyAttack.State.WINDUP
		if not _landed and a.state == EnemyAttack.State.RECOVER:
			_landed = true
			PilsalMix.on_struck(boss)


## 마지막 타를 쳤나. 끝까지 휘두르는 틀(SwingThrough)은 예고가 떴으면 반드시 친다: 예고 중에 찬 휘청은 친 바로 그 틀에
## (이 tick보다 먼저) 걸려 회복을 못 본다.
func _struck() -> bool:
	var f := BossFrame.of(boss)
	return _landed or (_last_wind and f != null and f.swing_through)


## 벌도 상도 없이 접고 평소 싸움으로 (BossPilsalAnswer.let_go).
func fold() -> void:
	var a := boss.attack
	a.remove_meta(LOCK)
	a.release_cue()
	BossPilsalAnswer.clear(boss)
	if in_chain(a.data) and not a.patterns.is_empty():
		AttackSwap.restore(a, a.pick_next(INF))
	state = State.WAIT
	left = 0.0 if clock else data.every
	waited = 0.0


## 사슬 끝: 쓰러짐 창.
func _finish(a: EnemyAttack) -> void:
	if _started and not _struck() and BossBreak.broken(boss) and not boss.has_meta(BossFrame.GROGGY):
		BreakSlump.cut(boss)  # 답을 푼 것이 아니라 많이 때려 휘청해 끊김: 왜 끝났는지 글로 (메인 12-23)
	a.remove_meta(LOCK)
	a.release_cue()
	if clock:
		clock.rest()  # 다음 필살까지 적어도 pilsal_min_gap초
	BossPilsalAnswer.clear(boss)
	if in_chain(a.data) and not a.patterns.is_empty():  # 예고가 끊긴 채(휘청·기절) 끝났으면 큰 기술이 평소 공격으로 남지 않게
		AttackSwap.restore(a, a.pick_next(INF))
	state = State.DOWN
	var failed := data.fail_recover >= 0.0 and BossPilsalDodge.take_failed(boss)  # 마지막 칼을 못 피함: 휘청 없이 짧게 쉼
	left = data.fail_recover if failed else data.down_time
	boss.set_meta(DOWNS, int(boss.get_meta(DOWNS, 0)) + 1)
	if failed:
		a.hold(data.fail_recover)
		return
	PilsalMix.tired(boss, data.down_time)
	BossReel.reel(boss, data.down_time)  # 단계 전환 무적·광폭 외침 중이면 휘청은 안 걸리지만 창(주변 멈춤)은 그대로


## 시작 전에 접는다. restore면 끼워 둔 큰 기술을 평소 고르기로 되돌린다.
func _abort(a: EnemyAttack, restore: bool, fled := false) -> void:
	a.remove_meta(LOCK)
	a.release_cue()  # 창이 끊기면 (단계 전환·광폭) 모으기 멈춤이 남아 멍하던 것 (Codex 23 중간 2)
	if restore and a.data == data.start_attack() and not a.patterns.is_empty():
		AttackSwap.restore(a, a.pick_next(INF))
	BigBeatCueView.dismiss(boss)  # 접힌 필살의 푸는 법 글이 남지 않게 (늦은 타가 띄울 글보다 먼저)
	if clock:
		clock.give_back()  # 시작 못 한 필살은 다시 건다 (광폭 안에서 접혀도)
	if fled or not BossPilsalAnswer.unjudged(boss):  # 답을 볼 틈도 없이 접힌 필살은 칼도 거둔다 (fled = 걸어 멀리 가 못 시작: 그대로 벌)
		PilsalLateBlow.start(boss)  # 걸린 반드시 맞는 타는 굳힌 범위에 그래도 떨어진다 (걸어 도망 막음)
	if not fled and (clock == null or clock.pending):  # 걸어 도망한 것·버린 것(광폭)이 아니라 다시 걸릴 것만
		BossPilsalAnswer.give_back(boss)  # 다시 걸리는 것도 답이 있는 큰 필살로
		PilsalMix.give_back(boss)
	BossPilsalAnswer.clear(boss)
	BossBreakCheck.cancel(boss)  # 기 모으기 중 접힘: 체크도 끝 (그로기·실패 연출 없음)
	_skip()


## 접은 첫 칸 (fold_head): 첫 진짜 타 예고가 열린 때, 그 자리(영웅 쪽)에 첫 칸의 세우기·터짐 그림.
func _plant_head() -> void:
	var h := data.attack
	if not data.fold_head or h == null or h == data.start_attack() or boss.attack == null:
		return
	if h.spawn_on_strike:
		EnemyActions.plant(boss, h)
	if h.strike_vfx:
		Feedback.vfx_burst(h.strike_vfx, boss.attack.target_point, boss.attack.aim_dir, 1)


func _skip() -> void:
	state = State.WAIT
	left = data.retry
	waited = 0.0
