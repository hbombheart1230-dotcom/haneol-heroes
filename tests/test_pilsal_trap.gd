extends "res://tests/pilsal_window_rig.gd"
## 이만주 필살 답 '덫으로 꾀어 내닫아 피하기' (12-23): 덫 곁에서 꾀고 뛰어들 때 빠져야만 풀린다. 서 있기만, 지나가기만, 덫 없는 데서 피하기만으로는 안 풀린다.

const LIMANJU := preload("res://data/enemies/four_garrisons_chief.tres")
const D := preload("res://data/combat/limanju_trap.tres")
const VIEW := Rect2(-240, -330, 480, 620)
const S := PilsalTrapAnswer.Step


func _space(boss: Vector2) -> PilsalPushPlan.Space:
	var s := PilsalPushPlan.Space.new()
	s.boss = boss
	s.boss_r = 46.0
	return s


func test_frame_uses_the_trap() -> void:
	var f := LIMANJU.boss_feel.frame
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.TRAP)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_float(f.check_time).is_equal(0.0)
	assert_float(f.pilsal_answer.slump_gap).is_equal(0.0)  # 덫 자리에서 바로 무너진다 (끌려오지 않음)
	assert_str(f.pilsal_answer.hint).is_equal("덫 앞으로 꾀어, 뛰어들 때 내달려라")


## 어디서 시작해도: 덫 둘 이상, 하나는 가깝고, 이만주를 쫓아가는 길에는 없다.
func test_traps_are_near_but_never_on_the_way_to_him() -> void:
	var least := 9
	for boss: Vector2 in [Vector2(0, -150), Vector2(150, -60), Vector2(-170, 120), Vector2(0, 0), Vector2(60, 200), Vector2(-200, -250)]:
		for deg in range(0, 360, 45):
			var hero := (boss + Vector2.from_angle(deg_to_rad(deg)) * 110.0).clamp(VIEW.position, VIEW.end)
			var why := "%s %d" % [boss, deg]
			var home := HuntTrapPlan.perch(boss, hero, PackedVector2Array(), D, VIEW, _space(boss))
			assert_float(home.distance_to(hero)).override_failure_message(why).is_greater(200.0)
			var traps := HuntTrapPlan.place(home, hero, 3, D, VIEW, _space(boss))
			least = mini(least, traps.size())
			assert_int(traps.size()).override_failure_message(why).is_greater_equal(2)
			assert_float(traps[0].distance_to(hero)).override_failure_message(why).is_less_equal(D.walk_max)
			for i in traps.size():
				assert_float(HuntTrapPlan.off_lane(traps[i], hero, home)).override_failure_message(why).is_greater_equal(D.lane)
				for j in i:
					assert_float(traps[i].distance_to(traps[j])).override_failure_message(why).is_greater_equal(D.apart)
	print("[trap] 가장 적은 덫 %d" % least)


## 걸어서는 못 나가고 내닫기 한 번이면 나간다 (네 영웅).
func test_only_a_dash_gets_out() -> void:
	for h: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		assert_float(hero.move_speed * (D.leap_time - 0.25)).override_failure_message(h).is_less(D.leap_r)
		assert_float(hero.dash_distance).override_failure_message(h).is_greater(D.leap_r + 20.0)


func _to(b: Enemy, step: int, most: int = 900) -> PilsalTrapAnswer:
	var a := PilsalTrapAnswer.of(b)
	for i in most:
		if PilsalTrapAnswer.of(b) == null or a.step == step:
			break
		_step(b)
	return a


## 덫 곁에서 꾀고 away만큼 빠진다.
func _lure(b: Enemy, at: Vector2, away: float) -> PilsalTrapAnswer:
	var a := _to(b, S.AIM)
	player.global_position = at
	_to(b, S.LEAP)
	_step(b, 15)
	player.global_position = at + Vector2(0, away)
	for i in 60:
		if a.step != S.LEAP:
			break
		_step(b)
	return a


func test_lure_then_dash_springs_his_own_trap() -> void:
	var b := _open(LIMANJU)
	var at := PilsalTrapAnswer.of(b).live()[0]
	var hp := player.health.current
	var a := _lure(b, at + Vector2(30, 0), 220.0)
	assert_int(a.step).is_equal(S.CAUGHT)
	assert_vector(b.global_position).is_equal_approx(at, Vector2.ONE)
	for i in 120:
		if b.has_meta(BossFrame.GROGGY):
			break
		_step(b)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0))).is_equal(1)
	assert_int(player.health.current).is_equal(hp)
	assert_bool(b.has_meta(PilsalHop.LIFT)).is_false()
	_drop()


## 안 피하면 맞고 덫도 안 물린다 · 덫 없는 데로 꾀면 피하기만 한 것.
func test_staying_is_hit_and_luring_elsewhere_only_dodges() -> void:
	var b := _open(LIMANJU)
	var at := PilsalTrapAnswer.of(b).live()[0]
	var hp := player.health.current
	var a := _lure(b, at, 0.0)
	assert_int(a.step).is_equal(S.REST)
	assert_int(player.health.current).is_less(hp)
	assert_int(a.tries).is_equal(1)
	hp = player.health.current
	var bare := at + (at - a.live()[1]).normalized() * 260.0
	a = _lure(b, bare, 220.0)
	assert_int(a.step).is_equal(S.REST)
	assert_int(player.health.current).is_equal(hp)
	assert_int(a.tries).is_equal(2)
	_drop()


## 스쳐 지나간 덫은 안 밝아지고 안 문다. 밟아도 영웅은 멀쩡하다.
func test_passing_by_does_not_arm() -> void:
	var b := _open(LIMANJU)
	var a := _to(b, S.AIM)
	while now < a.leap_at - 0.15:
		_step(b)
	var hp := player.health.current
	player.global_position = a.live()[0]
	_to(b, S.LEAP)
	assert_int(a.armed).is_equal(-1)
	assert_int(player.health.current).is_equal(hp)
	_drop()


func test_three_misses_lead_to_the_last_leap() -> void:
	var b := _open(LIMANJU)
	var a := PilsalTrapAnswer.of(b)
	var t := 0
	while PilsalTrapAnswer.of(b) and t < 1200:
		player.global_position = Vector2(4000, 4000)  # 덫과 아주 먼 데
		_step(b)
		t += 1
	assert_int(a.tries).is_equal(D.leaps)
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_true()
	assert_float(b.attack.hold_left).is_less(0.6)
	assert_float(t * DT).is_less_equal(PilsalTrapAnswer.longest(D, 0) + 0.2)
	_drop()


## '지금!'이 덮은 안내는 다음 노림에 다시 뜬다 (12-28).
func test_the_hint_comes_back_for_the_next_try() -> void:
	var b := _open(LIMANJU)
	var a := _lure(b, PilsalTrapAnswer.of(b).live()[0], 0.0)
	assert_int(a.tries).is_equal(1)
	assert_str(BigBeatCueView.of(b).stagger_word).is_not_equal(LIMANJU.boss_feel.frame.pilsal_answer.hint)
	a = _to(b, S.AIM)
	assert_str(BigBeatCueView.of(b).stagger_word).is_equal(LIMANJU.boss_feel.frame.pilsal_answer.hint)
	_drop()


## 노림이 시작될 때 내닫기 한 칸은 늘 있다.
func test_a_dash_is_always_there() -> void:
	var b := _open(LIMANJU)
	player.dash.charges = 0
	_to(b, S.AIM)
	assert_int(player.dash.charges).is_greater_equal(1)
	_drop()


func test_hard_feints_and_hell_hides_a_shut_trap() -> void:
	assert_int(D.feint_from[0]).is_greater_equal(D.leaps)
	assert_int(D.feint_from[1]).is_less(D.leaps)
	assert_int(D.fakes[2]).is_greater(0)
	assert_float(PilsalTrapAnswer.longest(D, 2)).is_less(12.0)


## 사냥 덫 = 표시마다 쇠덫, 사냥 도약 = 얼음 송곳과 길 (메인 12-23). 옛 그림은 안 그린다.
func test_skill_art_is_jaws_and_spikes() -> void:
	var seen := 0
	for m in _marks(LIMANJU, {}):
		assert_bool(m.jaws).is_true()
		seen += 1
	assert_int(seen).is_equal(2)
	var el := LIMANJU.attack_fx.element_set()
	assert_bool(el.spike_leaps.has("사냥 도약")).is_true()
	assert_bool(el.spike_leaps.has("beat_hunt_leap")).is_true()


func _marks(r: Resource, seen: Dictionary) -> Array[BossMarkData]:
	var out: Array[BossMarkData] = []
	if r == null or seen.has(r):
		return out
	seen[r] = true
	if r is BossMarkData and (r as BossMarkData).top_vfx:
		out.append(r)
	for pr in r.get_property_list():
		if not (int(pr["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = r.get(pr["name"])
		for x: Variant in (v if v is Array else [v]):
			if x is Resource and not (x is Script) and not (x is Texture2D):
				out.append_array(_marks(x, seen))
	return out


## 기술 덫: 치면 맞물리고, 예고가 끊기면 다물리지 않고 사라진다.
func test_skill_trap_snaps_or_fades() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var on := [true]
	var a := TrapSnapFx.lay(host, Vector2.ZERO, 95.0, func() -> bool: return on[0])
	var b := TrapSnapFx.lay(host, Vector2(200, 0), 95.0, func() -> bool: return on[0])
	if a == null:  # 시계를 쥔 판에서는 그림이 없다
		return
	a._process(0.5)
	assert_float(a._open()).is_greater(0.9)
	a.snap()
	a._process(0.06)
	assert_float(a._open()).is_less(0.2)
	on[0] = false
	b._process(0.01)
	b._process(0.3)
	assert_bool(b.is_queued_for_deletion()).is_true()


## 쇠덫 몸: 벌어지면 낮고 넓고, 다물리면 두 턱이 솟는다. 한 번 만든 묶음을 다시 쓴다. 눈밭은 덫이 알아채는 자리를 넘지 않는다.
func test_steel_trap_shape() -> void:
	var tall := func(open: float) -> float:
		var up := 0.0
		for p: Vector2 in SteelTrapMesh.part(SteelTrapMesh.Part.BACK, open)["pts"]:
			up = minf(up, p.y)
		return -up
	assert_float(tall.call(0.0)).is_greater(0.7)
	for w in 2:
		var m := SteelTrapMesh.part(w, 1.0, true)
		assert_int(m["pts"].size()).is_equal(m["cols"].size())
		assert_int(m["pts"].size() % 3).is_equal(0)
		assert_int(m["pts"].size()).is_between(100, 3000)
		assert_bool(is_same(m, SteelTrapMesh.part(w, 1.0, true))).is_true()
	assert_float(SteelTrap.snap(0.0)).is_equal(1.0)
	assert_float(SteelTrap.snap(0.05)).is_less(0.05)
	var s := SnowPatch.new()
	s._heap(Vector2.ZERO, 100.0, 68.0, Color.WHITE, 3)
	for p in s._pts:
		assert_float(p.length()).is_less_equal(104.0)


## 필살을 통째로 못 풀어도 (도약 셋 + 마지막 사냥 도약) 체력의 반 (사용자 12-14 "다 맞으면 50%").
func test_failing_everything_costs_half() -> void:
	var last := LIMANJU.boss_feel.big_beat.attack
	while last.follow_up:
		last = last.follow_up
	assert_float(D.leap_frac * D.leaps + last.frame_hp_frac).is_equal_approx(0.5, 0.01)


## 착지 송곳: 작은 착지(덫 뒤 도약)도 몸 밖으로 보이되 판정의 1.3배를 안 넘고, 큰 착지는 그대로 (30).
func test_landing_spikes_show_past_the_body() -> void:
	assert_float(BossElementFx.spike_radius(98.0)).is_between(98.0 * 1.2, 98.0 * 1.3 + 0.01)
	assert_float(BossElementFx.spike_radius(150.0)).is_equal_approx(150.0 * 0.95, 0.01)


## 기술 덫: 다물리는 순간 쇠가 한 번 번쩍이고 곧 꺼진다 (30).
func test_snap_glints_once() -> void:
	assert_float(TrapSnapFx.glint(-0.01)).is_equal(0.0)
	assert_float(TrapSnapFx.glint(0.0)).is_equal(1.0)
	assert_float(TrapSnapFx.glint(0.06)).is_between(0.2, 0.6)
	assert_float(TrapSnapFx.glint(TrapSnapFx.GLINT)).is_equal(0.0)


## 문 순간의 얼음 (30): 경첩에서 먼저 자라 꼭대기에서 만나고, 자리는 다물린 턱 위 (꼭대기가 경첩보다 높다). 다물리기 전엔 없다.
func test_frost_climbs_the_jaw_from_both_hinges() -> void:
	assert_float(TrapFrost.on_jaw(0.0, 70.0).x).is_equal_approx(-70.0, 0.1)
	assert_float(TrapFrost.on_jaw(1.0, 70.0).x).is_equal_approx(70.0, 0.1)
	assert_float(TrapFrost.on_jaw(0.5, 70.0).y).is_less(-30.0)
	assert_float(TrapFrost.grown(0.0, 0.03)).is_greater(0.0)
	assert_float(TrapFrost.grown(0.5, 0.03)).is_equal(0.0)
	for u: float in [0.0, 0.25, 0.5, 1.0]:
		assert_float(TrapFrost.grown(u, TrapFrost.RUN + TrapFrost.GROW)).is_equal_approx(1.0, 0.001)
	assert_float(TrapFrost.SHUTTING + TrapFrost.RUN + TrapFrost.GROW).is_less(TrapSnapFx.HOLD * 0.5)  # 다 자란 모습을 볼 틈이 있다


## 다리는 정말 물렸을 때만 언다: 빈 덫과 빠져나간 영웅에게는 턱에만 낀다 (독립 검토 12-25).
func test_legs_freeze_only_when_the_trap_bites() -> void:
	for bit: bool in [false, true]:
		var host: Node2D = auto_free(Node2D.new())
		add_child(host)
		var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
		e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
		add_child(e)
		e.set_physics_process(false)
		var f := TrapSnapFx.lay(host, Vector2.ZERO, 95.0, func() -> bool: return true)
		e.set_meta(TrapSnapFx.CENTER, weakref(f))
		e.attack.last_hit = bit
		assert_bool(TrapSnapFx.hit(e)).is_true()
		assert_object(f._frost).is_not_null()
		assert_bool(f._frost.legs).is_equal(bit)
