extends GdUnitTestSuite
## 오시와케: 글 그대로 "물러나 불화살로 내달아라"를 하는 손이 푼다 (사용자 12-24 "오시와케 기꺾 안 걸려").
## 진짜 영웅 물리 (걷기·내닫기)와 진짜 불화살·되받은 획을 한 틱씩 돌린다. 손은 화면에 보이는 것만 안다: 바닥 붓 자국까지 물러나고,
## 불화살이 내닫기 거리쯤 오면 그쪽으로 내닫는다.

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]
const DATA := "res://data/combat/pilsal_answer/oshiwake_fire_arrow.tres"
const DT := 1.0 / 60.0

var _t := 100.0


func before_test() -> void:
	BossSim.reset_globals()  # 같은 조각의 앞 스위트가 남긴 멈춤·예고 상태에 걸려 되받기가 0이던 것 (28)
	_t = 100.0
	EnemyAttack.clock = func() -> float: return _t


func after_test() -> void:
	EnemyAttack.clock = Callable()
	ArrowDeflect.reset()


func _d() -> PilsalAnswerData:
	return load(DATA) as PilsalAnswerData


func _hero(id: String, at: Vector2) -> Player:
	var hd := load("res://data/heroes/%s.tres" % id) as HeroData
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	var c := SkillCaster.new()
	c.name = "SkillCaster"
	c.player = p
	c.kit = hd.kit
	p.add_child(c)
	add_child(p)
	p.set_physics_process(false)
	c.set_physics_process(false)
	c.set_process(false)
	p.dash_distance = hd.dash_distance
	p.dash_duration = hd.dash_duration
	p.move_speed = hd.move_speed
	p.dash = DashCharges.new(hd.max_dash_charges, p.dash_recharge_time)
	p.global_position = at
	return p


## 답 창 하나를 hand로 끝까지: {hits 되받아 맞힌 수, left 남은 것 (0 = 풀림), hurt 불화살에 맞은 수}.
func _window(id: String, hand: Callable, from_px: float = 110.0) -> Dictionary:
	GameTime.reset()  # 앞 창의 되받아 맞힘이 건 멈춤 (실제 시각)이 남으면 물리 틀 길이가 줄어 다음 영웅이 못 움직인다 — 기계 빠르기에 따라 가끔 빨강이던 까닭 (12-24)
	await get_tree().physics_frame
	await get_tree().physics_frame  # 물리 프레임 안에서 굴린다: 밖이면 move_and_slide가 앞 그리기 틀 길이를 써 영웅이 거의 안 움직였다 (28)
	var p := _hero(id, Vector2(0, from_px))
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2.ZERO)
	e.set_physics_process(false)
	var d := _d()
	e.set_meta(BossPilsalAnswer.UNTIL, _t + d.time)
	PilsalReflectAnswer.start(e, d)
	var hp := p.health.max
	var hurt := 0
	var out := {"hits": 0, "left": 1, "hurt": 0}
	for i in roundi(d.time * 60.0):
		_t += DT
		p.health.current = hp
		hand.call(p, e, i)
		p._physics_process(DT)
		PilsalReflectAnswer.tick(e)
		for n in sp.get_children():
			if n.is_queued_for_deletion():
				continue
			if n is EnemyArrow:
				n.set_physics_process(false)
				if (n as EnemyArrow).step(DT):
					n.free()
			elif n is ArrowDeflect:
				n.set_physics_process(false)
				(n as ArrowDeflect).step(DT)
		if p.health.current < hp:
			hurt += 1
		out = {"hits": int(e.get_meta(PilsalReflectAnswer.HITS)), "left": BossPilsalAnswer.left(e), "hurt": hurt}
		if out["left"] == 0:
			break
	BossPilsalAnswer.clear(e)
	for n in sp.get_children():
		if n is EnemyArrow or n is ArrowDeflect or n is PilsalReflectView:
			n.free()
	e.free()  # 남기면 다음 창의 영웅이 겹친 몸들에 끼어 못 걷는다 (한 틱 5.7px가 0.3px, 28)
	p.free()
	return out


func _arrow(e: Enemy) -> EnemyArrow:
	for n in e.get_parent().get_children():
		if n is EnemyArrow and not n.is_queued_for_deletion():
			return n
	return null


## 물러날 자리까지 걷는다 (바닥 붓 자국이 금빛이 되는 거리 + 조금).
func _back_off(p: Player, e: Enemy, past: float = 12.0) -> bool:
	var off := p.global_position - e.global_position
	var there := off.length() >= _d().reflect_min_px + past
	p.set_move_input(Vector2.ZERO if there else off.normalized())
	return there


## 글대로: 물러나 서 있다가, 불화살이 제 내닫기 거리 안에 오면 불화살 쪽으로.
func _as_told(p: Player, e: Enemy, _i: int) -> void:
	var there := _back_off(p, e)
	var a := _arrow(e)
	if there and a and not p.is_dashing() and a.global_position.distance_to(p.global_position) < p.dash_distance + 20.0:
		p.request_dash((a.global_position - p.global_position).normalized())


func test_doing_what_the_text_says_breaks_him_with_every_hero() -> void:
	for id: String in HEROES:
		var r := await _window(id, _as_told)
		assert_int(r["left"]).override_failure_message("%s 글대로 했는데 안 풀림: %s" % [id, r]).is_equal(0)
		assert_int(r["hits"]).is_equal(2)


## 뒤로·옆으로 내달아도 (불화살이 곁에 왔을 때) 되받는다.
func test_dashing_back_or_sideways_works_too() -> void:
	for id: String in HEROES:
		for turn: float in [PI, PI * 0.5, -PI * 0.5]:
			var r := await _window(id, func(p: Player, e: Enemy, _i: int) -> void:
				var there := _back_off(p, e)
				var a := _arrow(e)
				if there and a and not p.is_dashing() and a.global_position.distance_to(p.global_position) < 95.0:
					p.request_dash((a.global_position - p.global_position).normalized().rotated(turn)))
			assert_int(r["left"]).override_failure_message("%s %d도: %s" % [id, rad_to_deg(turn), r]).is_equal(0)


## 붙어 패기만 하는 손: 대장 곁에 서서 대장 쪽으로 자주 내닫는다. 하나도 못 되받고, 불화살에 맞지도 않는다.
func test_a_hand_that_only_brawls_returns_nothing() -> void:
	for id: String in HEROES:
		for every: int in [40, 63, 97]:
			var r := await _window(id, func(p: Player, e: Enemy, i: int) -> void:
				var off := e.global_position - p.global_position
				p.set_move_input(off.normalized() if off.length() > 150.0 else Vector2.ZERO)
				if i % every == every - 1 and not p.is_dashing():
					p.request_dash(off.normalized()), 140.0)
			assert_int(r["hits"]).override_failure_message("%s %d틀마다: %s" % [id, every, r]).is_equal(0)


## 물러난 자리에 그냥 서 있으면 맞지만, 쏘고 나서 적어도 0.55초는 볼 틈이 있다.
func test_standing_still_gives_time_to_react() -> void:
	var d := _d()
	var reach := d.shot.projectile_radius + 22.0
	assert_float((d.reflect_min_px - reach) / d.shot.projectile_speed).is_greater(0.55)
	var r := await _window("yi_sun_sin", func(p: Player, e: Enemy, _i: int) -> void: _back_off(p, e))
	assert_int(r["hits"]).is_equal(0)
	assert_int(r["hurt"]).is_greater(0)


## 물러날 자리는 어느 영웅의 붙어 패는 자리보다 밖 (사임당 붓 230의 절반 + 대장 몸).
func test_the_place_is_outside_brawling() -> void:
	for id: String in HEROES:
		var hd := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(_d().reflect_min_px).override_failure_message(id).is_greater(46.0 * 1.25 + hd.attack.melee_range * 0.5)
