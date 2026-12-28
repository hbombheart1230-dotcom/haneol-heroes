class_name PilsalTrapAnswer
extends RefCounted
## 필살 답 TRAP (이만주 '덫으로 꾀어 내닫아 피하기', 사용자 12-23): 이만주가 물러나 영웅을 노리다 덮치기를 leaps번. 뛸 때 자리가 굳는다.
## 영웅이 벌어진 덫 곁에 arm초 서 있으면 덫이 밝아지고, 밝은 채 뛰어들게 한 뒤 내달아 빠지면 이만주가 그 덫을 밟고 고꾸라져 기꺾.
## 못 빠지면 맞고 덫도 안 물린다. 덫 없는 데로 꾀면 그냥 피한 것. 다 놓치면 창이 끝나고 마지막 사냥 도약이 반드시 맞는다.
## 어려움부터는 뛰기 전에 몸만 움찔 내민다 (붉은 원·'지금!' 없음). 난수 없음. 그림은 PilsalTrapView.
## 봇·도구는 lure_spot() · escape() · leaping() · leap_at만 읽는다.

const META := &"pilsal_trap"
enum Step { HOP, AIM, LEAP, REST, CAUGHT }

var boss: Enemy
var data: PilsalAnswerData
var d: HuntTrapData
var traps: Array[Dictionary] = []  # {at, fake}
var step := Step.HOP
var from := Vector2.ZERO  # 이번 걸음의 처음 자리
var home := Vector2.ZERO  # 노리는 자리
var t0 := 0.0
var t1 := 0.0
var leap_at := INF
var aim_to := Vector2.ZERO  # 굳은 자리
var near := -1  # 영웅 곁의 덫
var near_for := 0.0
var armed := -1  # 뛰는 순간 밝았던 덫
var feint_at := INF
var tries := 0
var bitten := false
var won := false
var last := 0.0
var view: PilsalTrapView


static func of(e: Enemy) -> PilsalTrapAnswer:
	return e.get_meta(META) as PilsalTrapAnswer if e != null and e.has_meta(META) else null


## 셋을 다 놓칠 때까지 걸리는 시간 (초).
static func longest(d: HuntTrapData, mode: int) -> float:
	var feints := maxi(d.leaps - int(HuntTrapData.at(d.feint_from, mode)), 0)
	return (d.hop_time + d.leap_time + d.rest) * d.leaps + float(HuntTrapData.at(d.first_aim, mode)) + float(HuntTrapData.at(d.aim, mode)) * (d.leaps - 1) + d.feint_time * feints


static func start(e: Enemy, a: PilsalAnswerData) -> void:
	var run := PilsalTrapAnswer.new()
	run.boss = e
	run.data = a
	run.d = a.trap
	var p := MetaRef.valid(e.target) as Player
	var hero := p.global_position if p else e.global_position + Vector2(0, 200)
	var s := PilsalPushPlan.space_of(e, p) if p else PilsalPushPlan.Space.new()
	var r := PilsalAnswerSpots.view_rect()
	run.home = HuntTrapPlan.perch(e.global_position, hero, PackedVector2Array(), run.d, r, s)
	var fakes := int(HuntTrapData.at(run.d.fakes, e.difficulty_mode))
	var spots := HuntTrapPlan.place(run.home, hero, run.d.count, run.d, r, s)
	for i in spots.size():
		run.traps.append({"at": spots[i], "fake": i > 0 and i >= spots.size() - fakes})  # 첫째는 늘 진짜
	var now := EnemyAttack.now_sec()
	run.last = now
	run._begin(Step.HOP, run.d.hop_time)
	run.view = PilsalTrapView.make(run)
	e.set_meta(META, run)
	var most := longest(run.d, e.difficulty_mode) + 2.0
	e.set_meta(BossPilsalAnswer.UNTIL, now + most)
	e.remove_meta(PilsalRange.RANGE_FOR)  # 마지막 도약의 범위는 셋을 다 놓친 뒤에 (덮칠 자리와 겹치지 않게)
	BossPilsalAnswer.hold_back(e, most)


func mode() -> int:
	return boss.difficulty_mode


## 벌어진 진짜 덫 자리.
func live() -> PackedVector2Array:
	var out := PackedVector2Array()
	for t in traps:
		if not t["fake"]:
			out.append(t["at"])
	return out


## 지금 밝은 덫 (-1 = 없음).
func lit() -> int:
	return armed if step == Step.LEAP or step == Step.CAUGHT else (near if near_for >= d.arm else -1)


## 영웅 곁의 덫이 밝아지는 몫 0~1 (1 = 물 준비).
func charge() -> float:
	return clampf(near_for / maxf(d.arm, 0.01), 0.0, 1.0) if near >= 0 else 0.0


func leaping() -> bool:
	return step == Step.LEAP


## 꾀러 갈 자리: 가장 가까운 진짜 덫.
func lure_spot(hero: Vector2) -> Vector2:
	var best := hero
	var low := INF
	for at in live():
		if hero.distance_to(at) < low:
			low = hero.distance_to(at)
			best = at
	return best


## 내달아 빠질 쪽.
func escape(hero: Vector2) -> Vector2:
	var p := MetaRef.valid(boss.target) as Player
	return HuntTrapPlan.escape(hero, boss.global_position, d.leap_r + 60.0, PilsalAnswerSpots.view_rect(), PilsalPushPlan.space_of(boss, p)) if p else Vector2.DOWN


## 이번 걸음이 찬 몫 0~1.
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
	match step:
		Step.HOP:
			_fly(home, d.lift * 0.5, false)
			if now >= t1:
				_down()
				_aim_begin(p)
		Step.AIM:
			_stand(p, dt)
			boss.global_position = home + _lunge(p, now)
			if now >= leap_at:
				_leap(p)
		Step.LEAP:
			_fly(traps[armed]["at"] if armed >= 0 else aim_to, d.lift, true)
			if now >= t1:
				_down()
				_land(p)
		Step.REST:
			if now < t1:
				return
			if tries >= d.leaps:
				boss.set_meta(BossPilsalAnswer.UNTIL, now)  # 다 놓쳤다: 마지막 사냥 도약으로
				boss.attack.hold_left = 0.2  # 남겨 둔 쉼을 거둔다
				return
			home = HuntTrapPlan.perch(boss.global_position, p.global_position, live(), d, PilsalAnswerSpots.view_rect(), PilsalPushPlan.space_of(boss, p))
			_begin(Step.HOP, d.hop_time)
		Step.CAUGHT:
			if now >= t1:
				won = true


func _aim_begin(p: Player) -> void:
	var secs := float(HuntTrapData.at(d.first_aim if tries == 0 else d.aim, mode()))
	feint_at = INF
	if tries >= int(HuntTrapData.at(d.feint_from, mode())):
		feint_at = EnemyAttack.now_sec() + secs
		secs += d.feint_time
	_begin(Step.AIM, secs)
	if tries > 0 and boss.has_meta(BossPilsalAnswer.HINT_NOW):  # '지금!'이 안내를 덮었다: 다음 기회에 다시
		BigBeatCueView.stagger(boss, data.hint, secs, data.hint_px, 0.2)
	leap_at = t1
	near = -1
	near_for = 0.0
	armed = -1
	if p.dash.charges < 1:  # 빠질 내닫기 한 칸은 늘 있게
		p.dash.charges = 1


## 덫 곁에 서 있나 (이어서 센다).
func _stand(p: Player, dt: float) -> void:
	var was := near
	near = -1
	for i in traps.size():
		if not traps[i]["fake"] and p.global_position.distance_to(traps[i]["at"]) <= d.lure:
			near = i
	near_for = near_for + dt if near >= 0 and near == was else 0.0


## 움찔: 몸만 영웅 쪽으로 내밀었다 거둔다.
func _lunge(p: Player, now: float) -> Vector2:
	var k := (now - feint_at) / (d.feint_time * 0.6)
	if k < 0.0 or k >= 1.0:
		boss.remove_meta(PilsalHop.LIFT)
		return Vector2.ZERO
	if k < 0.12 and Feedback.instance and not boss.has_meta(PilsalHop.LIFT):
		Feedback.instance.play(&"e_swing", 0.0, 1.3)
		EnemySprite.show_pose(boss, &"l_leap", d.feint_time * 0.6)
	boss.set_meta(PilsalHop.LIFT, 26.0 * sin(PI * k))
	return (p.global_position - home).normalized() * d.feint_px * sin(PI * k)


## 뛴다: 자리가 굳고, 그때 밝은 덫이 이빨을 기다린다.
func _leap(p: Player) -> void:
	armed = near if near_for >= d.arm else -1
	var sp := boss.get_parent() as EnemySpawner
	aim_to = WalkArea.clamp_point(sp.walk_area, p.global_position) if sp and sp.walk_area.size() >= 3 else p.global_position
	_begin(Step.LEAP, d.leap_time)
	EnemySprite.show_pose(boss, &"slam", d.leap_time + 0.15)
	if is_instance_valid(view):
		view.go()
	BigBeatCueView.stagger(boss, "지금!", 0.5, 110, 0.2)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_buk", 0.0, 1.25)


func _fly(to: Vector2, high: float, hard: bool) -> void:
	var k := share()
	boss.global_position = from.lerp(to, pow(k, 1.3) if hard else k * k * (3.0 - 2.0 * k))
	boss.set_meta(PilsalHop.LIFT, PilsalHop.height(k, high))


func _down() -> void:
	boss.remove_meta(PilsalHop.LIFT)


## 떨어졌다: 영웅이 아직 그 안이면 맞고, 빠졌고 덫이 밝았으면 물린다.
func _land(p: Player) -> void:
	var fb := Feedback.instance
	if fb:
		fb.play(&"e_heavy", 0.0, 0.8)
		fb.add_trauma(0.4)
	var hit := p.global_position.distance_to(aim_to) <= d.leap_r and not p.is_dashing()
	if is_instance_valid(view):
		view.landed(from, boss.global_position, not hit and armed >= 0)
	if not hit and armed >= 0:
		_bite(p)
		return
	if hit:
		p.apply_hit(maxi(roundi(p.health.max * d.leap_frac * BossFrame.level_mult(BossFrame.of(boss), mode())), 1), &"pilsal_leap")
	armed = -1
	tries += 1
	_begin(Step.REST, d.rest)


## 덫이 다물렸다: 그 자리에서 고꾸라진다.
func _bite(p: Player) -> void:
	bitten = true
	_begin(Step.CAUGHT, d.fall)
	boss.set_meta(BossPilsalAnswer.UNTIL, t1 + 1.0)
	BossPilsalAnswer.hold_back(boss, d.fall + 0.3)
	p.grant_invulnerability(d.fall)
	EnemySprite.show_pose(boss, &"hit", d.fall)
	BigBeatCueView.dismiss(boss)
	BigBeatCueView.stagger(boss, data.finish_text, d.fall + 0.2, 84, 0.72)  # 아래쪽: 물린 이만주를 안 가리게
	if is_instance_valid(view):
		view.bite(armed, (p.global_position - boss.global_position).normalized())
	GameTime.stop(boss.get_tree(), 0.13, 0.05, 0.0, true, 0.0, &"pilsal_trap")
	var fb := Feedback.instance
	if fb:
		fb.play(&"slash", 0.0, 0.6)
		fb.play(&"gugak_buk", 0.0, 0.7)
		fb.add_trauma(0.6)


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	e.remove_meta(PilsalHop.LIFT)
	if is_instance_valid(a.view):
		a.view.finish(a.won)
	e.remove_meta(META)
