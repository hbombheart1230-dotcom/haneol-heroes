class_name PilsalTrapAnswer
extends RefCounted
## 필살 답 TRAP (이만주 '제 덫에 걸리게', 12-23 사용자 "이만주를 좀 바꿔줘 개성있게"): 이만주가 물러나 영웅을 노리다 덮치기를 leaps번.
## 영웅이 열린 덫을 저와 이만주 사이에 두고 서 있으면 (HuntTrapPlan.blocks, stand초 이어) 덮치다 제 덫을 밟고 고꾸라져 기꺾.
## 아니면 굳은 자리에 떨어진다 (비켜서면 안 맞음). 다 놓치면 창이 끝나고 마지막 사냥 도약이 반드시 맞는다. 난수 없음. 그림은 PilsalTrapView.
## 봇·도구는 stand_spot()과 leap_at만 읽는다.

const META := &"pilsal_trap"
enum Step { HOP, AIM, LEAP, REST, CAUGHT }

var boss: Enemy
var data: PilsalAnswerData
var d: HuntTrapData
var traps: Array[Dictionary] = []  # {at, fake, shut (다시 열리는 때)}
var step := Step.HOP
var from := Vector2.ZERO  # 이번 걸음의 처음 자리
var home := Vector2.ZERO  # 노리는 자리 · 떨어질 자리
var t0 := 0.0
var t1 := 0.0
var leap_at := INF
var aim_to := Vector2.ZERO  # 굳은 자리
var locked := false
var hid := -1
var hid_for := 0.0
var caught := -1
var tries := 0
var extra := false  # 지옥의 잇따른 도약
var won := false
var last := 0.0
var view: PilsalTrapView


static func of(e: Enemy) -> PilsalTrapAnswer:
	return e.get_meta(META) as PilsalTrapAnswer if e != null and e.has_meta(META) else null


## 셋을 다 놓칠 때까지 걸리는 시간 (초).
static func longest(d: HuntTrapData, mode: int) -> float:
	var one := d.hop_time + d.leap_time + d.rest + d.stand + float(HuntTrapData.at(d.again, mode)) + (d.leap_time + d.rest if float(HuntTrapData.at(d.again, mode)) > 0.0 else 0.0)
	return one * d.leaps + float(HuntTrapData.at(d.first_aim, mode)) + float(HuntTrapData.at(d.aim, mode)) * (d.leaps - 1)


static func start(e: Enemy, a: PilsalAnswerData) -> void:
	var run := PilsalTrapAnswer.new()
	run.boss = e
	run.data = a
	run.d = a.trap
	var p := MetaRef.valid(e.target) as Player
	var hero := p.global_position if p else e.global_position + Vector2(0, 200)
	var s := PilsalPushPlan.space_of(e, p) if p else PilsalPushPlan.Space.new()
	var r := BossPilsalAnswer.view_rect()
	run.home = HuntTrapPlan.perch(e.global_position, hero, PackedVector2Array(), run.d, r, s)
	var fakes := int(HuntTrapData.at(run.d.fakes, e.difficulty_mode))
	var spots := HuntTrapPlan.place(run.home, hero, run.d.count, run.d, r, s)
	for i in spots.size():
		run.traps.append({"at": spots[i], "fake": i > 0 and i >= spots.size() - fakes, "shut": 0.0})  # 첫째는 늘 진짜
	var now := EnemyAttack.now_sec()
	run.last = now
	run._begin(Step.HOP, run.d.hop_time)
	run.view = PilsalTrapView.make(run)
	e.set_meta(META, run)
	e.set_meta(BossPilsalAnswer.UNTIL, now + longest(run.d, e.difficulty_mode) + 2.0)
	e.remove_meta(PilsalRange.RANGE_FOR)  # 마지막 도약의 범위는 셋을 다 놓친 뒤에 (노리는 획과 겹치지 않게)
	BossPilsalAnswer.hold_back(e, longest(run.d, e.difficulty_mode) + 2.0)


func mode() -> int:
	return boss.difficulty_mode


func open(i: int) -> bool:
	return not traps[i]["fake"] and EnemyAttack.now_sec() >= float(traps[i]["shut"])


func live() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in traps.size():
		if open(i):
			out.append(traps[i]["at"])
	return out


## 지금 가서 서면 되는 자리 (가장 가까운 열린 진짜 덫 뒤). 없으면 영웅 자리.
func stand_spot(hero: Vector2) -> Vector2:
	var p := MetaRef.valid(boss.target) as Player
	if hid >= 0 or p == null:
		return hero
	var s := PilsalPushPlan.space_of(boss, p)
	var r := BossPilsalAnswer.view_rect()
	var best := hero
	var low := INF
	for at in live():
		var w := HuntTrapPlan.walk(home, hero, at, d, r, s)
		if w < low:
			low = w
			best = HuntTrapPlan.stand_at(home, at, d)
	return best


## 노림이 찬 몫 0~1 (그림: 획이 자란다).
func share() -> float:
	return clampf((EnemyAttack.now_sec() - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)


func _begin(what: Step, secs: float) -> void:
	step = what
	from = boss.global_position
	t0 = EnemyAttack.now_sec()
	t1 = t0 + secs


func tick() -> void:
	var p := MetaRef.valid(boss.target) as Player
	var now := EnemyAttack.now_sec()
	var dt := now - last
	last = now
	if p == null:
		return
	_step_on(p, now)
	match step:
		Step.HOP:
			_fly(home, d.lift * 0.6)
			if now >= t1:
				_land(false)
				_begin(Step.AIM, float(HuntTrapData.at(d.first_aim if tries == 0 else d.aim, mode())))
				leap_at = t1
				hid_for = 0.0
				EnemySprite.show_pose(boss, &"l_leap", 0.2)
		Step.AIM:
			boss.global_position = home
			_aim(p, now, dt)
		Step.LEAP:
			var to: Vector2 = traps[caught]["at"] if caught >= 0 else aim_to
			_fly(to, d.lift * (0.55 if caught >= 0 else 1.0))
			if now >= t1:
				_land(true)
				if caught >= 0:
					_bite(p)
				else:
					_miss(p)
		Step.REST:
			if now < t1:
				return
			if extra:
				_lock(p.global_position, float(HuntTrapData.at(d.again, mode())))
				return
			if tries >= d.leaps:
				boss.set_meta(BossPilsalAnswer.UNTIL, now)  # 다 놓쳤다: 마지막 사냥 도약으로
				boss.attack.hold_left = 0.2  # 남겨 둔 쉼을 거둔다
				return
			var s := PilsalPushPlan.space_of(boss, p)
			home = HuntTrapPlan.perch(boss.global_position, p.global_position, live(), d, BossPilsalAnswer.view_rect(), s)
			_begin(Step.HOP, d.hop_time)
		Step.CAUGHT:
			if now >= t1:
				won = true


## 노림: 덫이 가려 주면 그대로 두고, 아니면 끝 lock초에 자리가 굳는다.
func _aim(p: Player, now: float, dt: float) -> void:
	if locked:
		if now >= leap_at:
			_begin(Step.LEAP, d.leap_time)
			EnemySprite.show_pose(boss, &"slam", d.leap_time + 0.2)
		return
	var was := hid
	hid = -1
	for i in traps.size():
		if open(i) and HuntTrapPlan.blocks(home, p.global_position, traps[i]["at"], d):
			hid = i
			break
	hid_for = hid_for + dt if hid >= 0 and hid == was else 0.0
	if hid >= 0:
		if now >= leap_at and hid_for >= d.stand:  # 덫을 사이에 두고 서 있다: 제 덫으로
			caught = hid
			p.grant_invulnerability(d.leap_time + d.fall)
			_begin(Step.LEAP, d.leap_time)
			EnemySprite.show_pose(boss, &"slam", d.leap_time + 0.1)
			if Feedback.instance:
				Feedback.instance.play(&"e_swing", 0.0, 0.8)
	elif now >= leap_at - d.lock:
		_lock(p.global_position, d.lock)


func _lock(at: Vector2, secs: float) -> void:
	var sp := boss.get_parent() as EnemySpawner
	aim_to = WalkArea.clamp_point(sp.walk_area, at) if sp and sp.walk_area.size() >= 3 else at
	locked = true
	hid = -1
	home = boss.global_position
	if step != Step.AIM:
		_begin(Step.AIM, secs)
	leap_at = EnemyAttack.now_sec() + secs
	if Feedback.instance:
		Feedback.instance.play(&"gugak_buk", 0.0, 1.2)


func _fly(to: Vector2, high: float) -> void:
	var k := share()
	boss.global_position = from.lerp(to, k * k * (3.0 - 2.0 * k) if step == Step.HOP else pow(k, 1.4))
	boss.set_meta(PilsalHop.LIFT, PilsalHop.height(k, high))


func _land(hard: bool) -> void:
	boss.remove_meta(PilsalHop.LIFT)
	locked = false
	if hard and is_instance_valid(view):
		view.landed(from, boss.global_position)
	if hard and Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.8)
		Feedback.instance.add_trauma(0.35)


## 헛디뎠다: 떨어진 자리에 남아 있으면 다친다.
func _miss(p: Player) -> void:
	if p.global_position.distance_to(aim_to) <= d.leap_r and not p.is_dashing():
		p.apply_hit(maxi(roundi(p.health.max * d.leap_frac), 1), &"pilsal_leap")
	var more := float(HuntTrapData.at(d.again, mode())) > 0.0
	extra = more and not extra
	if not extra:
		tries += 1
	_begin(Step.REST, d.rest)


## 덫이 다물렸다: 영웅 앞에서 고꾸라진다.
func _bite(p: Player) -> void:
	_begin(Step.CAUGHT, d.fall)
	boss.set_meta(BossPilsalAnswer.UNTIL, t1 + 1.0)
	BossPilsalAnswer.hold_back(boss, d.fall + 0.3)
	EnemySprite.show_pose(boss, &"hit", d.fall)
	BigBeatCueView.dismiss(boss)
	BigBeatCueView.stagger(boss, data.finish_text, d.fall + 0.2, 84, 0.2)
	if is_instance_valid(view):
		view.bite(caught, (p.global_position - boss.global_position).normalized())
	GameTime.stop(boss.get_tree(), 0.13, 0.05, 0.0, true, 0.0, &"pilsal_trap")
	var fb := Feedback.instance
	if fb:
		fb.play(&"slash", 0.0, 0.6)
		fb.play(&"gugak_buk", 0.0, 0.7)
		fb.add_trauma(0.6)


## 영웅이 열린 덫을 밟았다 (내닫는 중·안 다치는 중엔 아님): 조금 다치고 잠깐 느려지고, 그 덫은 잠깐 닫힌다.
func _step_on(p: Player, now: float) -> void:
	if step == Step.CAUGHT or p.is_dashing() or p.is_invulnerable() or p.knock.active():
		return
	for i in traps.size():
		if open(i) and p.global_position.distance_to(traps[i]["at"]) <= d.step_r:
			traps[i]["shut"] = now + d.step_shut
			p.apply_hit(maxi(roundi(p.health.max * d.step_frac), 1), &"pilsal_trap")
			p.slow_for(d.step_slow.y, d.step_slow.x)
			if is_instance_valid(view):
				view.snap(i)
			if Feedback.instance:
				Feedback.instance.play(&"slash", 0.0, 0.8)
			return


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	e.remove_meta(PilsalHop.LIFT)
	if is_instance_valid(a.view):
		a.view.finish(a.won)
	e.remove_meta(META)
