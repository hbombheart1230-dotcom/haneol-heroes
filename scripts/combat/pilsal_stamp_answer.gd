class_name PilsalStampAnswer
extends RefCounted
## 필살 답 STAMP (묵포공 '낙관 찍기', 12-22): 전장 둘레 닫힌 두루마리 셋 위에 올라서면 영웅이 멈칫하며 큰 낙관을 쾅 내려찍고 두루마리가 펴진다.
## 셋을 다 찍으면 두루마리마다 먹 덩굴이 뻗어 묵포공을 옭아맴 (기세 꺾임 + 그로기).
## 치는 답이 아니고(모용희 도장과 다름), 내닫다 지나가는 것으로는 안 찍힌다 — 멈춰 올라서야 (12-22: 저절로 푸는 비율 5% 아래).
## 그동안 묵포공은 영웅 자리로 도토리를 하나씩 던진다 (약한 방해, 걸어서 비켜짐). 그림은 PilsalStampView.

const META := &"pilsal_stamp"

var boss: Enemy
var data: PilsalAnswerData
var spots := PackedVector2Array()
var stamped: Array[bool] = []
var on_for := 0.0  # 두루마리 위에 서 있던 시간
var last := 0.0
var busy_until := -INF
var bind_at := INF
var won := false
var acorn_at := 0.0
var acorns: Array[Dictionary] = []  # {at, land}
var view: PilsalStampView


static func of(e: Enemy) -> PilsalStampAnswer:
	return e.get_meta(META) as PilsalStampAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var run := PilsalStampAnswer.new()
	run.boss = e
	run.data = d
	run.last = EnemyAttack.now_sec()
	run.acorn_at = run.last + d.stamp_acorn_first
	var hero := BossFlagFar.fight_center(e)
	var sp := e.get_parent() as EnemySpawner
	run.spots = choose(hero.lerp(e.global_position, 0.35), hero, e.global_position, d, BossPilsalAnswer.view_rect())
	for i in run.spots.size():
		if sp:
			run.spots[i] = sp.safe_point(run.spots[i], run.spots[i], 40.0, 160.0)
		run.stamped.append(false)
	run.view = PilsalStampView.make(run)
	e.set_meta(META, run)


## 순수: 둘레 자리 셋 — 영웅·우두머리에게서 stamp_gap 넘게, 서로 가장 멀리.
static func choose(center: Vector2, hero: Vector2, boss_at: Vector2, d: PilsalAnswerData, r: Rect2) -> PackedVector2Array:
	var all := PackedVector2Array()
	for i in 16:
		var p := BossPilsalAnswer.clamp_into(center + Vector2.from_angle(TAU * i / 16.0) * d.far_px, r)
		if p.distance_to(hero) >= d.stamp_gap and p.distance_to(boss_at) >= d.stamp_gap:
			all.append(p)
	var out := PackedVector2Array()
	while out.size() < d.count and not all.is_empty():
		var best := 0
		var score := -INF
		for i in all.size():
			var near := INF
			for q in out:
				near = minf(near, all[i].distance_to(q))
			var v := near if not out.is_empty() else -absf(all[i].distance_to(hero) - d.far_px)
			if v > score:
				score = v
				best = i
		out.append(all[best])
		all.remove_at(best)
	return out


## 순수: 지금 찍히나 (올라서서 멈춘 시간, 내닫는 중 아님).
static func steps_on(hero: Vector2, at: Vector2, dashing: bool, stood: float, d: PilsalAnswerData) -> bool:
	return not dashing and hero.distance_to(at) <= d.stamp_px and stood >= d.stamp_stand


func count() -> int:
	return stamped.count(true)


func tick() -> void:
	var p := MetaRef.valid(boss.target) as Player
	var now := EnemyAttack.now_sec()
	var dt := now - last
	last = now
	if p == null:
		return
	if bind_at < INF:
		won = won or now >= bind_at
		return
	_acorns(p, now)
	if now < busy_until:
		p.hinder.hold(Vector2.ZERO, true, 1.0, 0.06)
		return
	var here := -1
	for i in spots.size():
		if not stamped[i] and p.global_position.distance_to(spots[i]) <= data.stamp_px:
			here = i
	on_for = on_for + dt if here >= 0 and not p.is_dashing() else 0.0
	if here >= 0 and steps_on(p.global_position, spots[here], p.is_dashing(), on_for, data):
		_stamp(p, here, now)


func _stamp(p: Player, i: int, now: float) -> void:
	stamped[i] = true
	on_for = 0.0
	busy_until = now + data.stamp_hold
	p.grant_invulnerability(data.stamp_hold + 0.15)  # 찍는 동안은 안 맞음 (답을 하다 벌받지 않게)
	p.hinder.hold(Vector2.ZERO, true, 1.0, data.stamp_hold)
	for c in p.get_children():
		if c is PlayerView:
			(c as PlayerView).play_oneshot((c as PlayerView).available_anim("attack3"), data.stamp_hold + 0.1)
	if is_instance_valid(view):
		view.stamp(i)
	GameTime.stop(boss.get_tree(), 0.09, 0.05, 0.0, true, 0.0, &"pilsal_stamp")
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_buk", 0.0, 0.8 + 0.15 * count())  # 찍을수록 높아지는 북
		fb.add_trauma(fb.feel.poise_trauma)
	BigBeatCueView.stagger(boss, "낙관 %d / %d" % [count(), spots.size()], 1.1, 76, 0.2)
	if count() >= spots.size():
		bind_at = now + data.stamp_hold + data.stamp_bind
		boss.set_meta(BossPilsalAnswer.UNTIL, bind_at + 1.0)
		BossPilsalAnswer.hold_back(boss, bind_at + 0.3 - EnemyAttack.now_sec())
		if is_instance_valid(view):
			view.bind(boss, data.stamp_hold, data.stamp_bind)


## 약한 방해: 영웅 자리에 도토리 하나씩 (둥근 예고, 걸어서 비킴).
func _acorns(p: Player, now: float) -> void:
	if now >= acorn_at and now >= busy_until \
			and now + data.stamp_acorn_time <= float(boss.get_meta(BossPilsalAnswer.UNTIL, INF)):  # 창이 끝난 뒤 떨어질 것은 안 던진다 (떨어지다 사라지던 것)
		acorn_at = now + data.stamp_acorn_every
		var a := {"at": p.global_position, "land": now + data.stamp_acorn_time}
		acorns.append(a)
		if is_instance_valid(view):
			view.acorn(a["at"], data.stamp_acorn_time, boss.global_position + Vector2(0, -90))
		EnemySprite.show_pose(boss, &"shout", 0.5)
	for a in acorns.duplicate():
		if now >= float(a["land"]):
			acorns.erase(a)
			if p.global_position.distance_to(a["at"]) <= data.stamp_acorn_px:
				p.apply_hit(data.lob_damage, &"pilsal_acorn")


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	if is_instance_valid(a.view):
		a.view.finish(a.won)
	e.remove_meta(META)
