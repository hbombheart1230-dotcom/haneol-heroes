extends GdUnitTestSuite
## 걷기 실제 속도 (12-22 손 봇·피할 여유 기준): 영웅 넷 × 상황 넷에서 1초 걸은 거리 / move_speed. [walk-speed] 줄.
## 진짜 Player 노드의 compute_velocity를 게임 틱(1/60)마다 부른다 (move_and_slide·충돌 없이 — 빈 바닥).
##  ① 적 없이 걷기   ② 자동 평타 거리 안 적 (자동 평타는 slow_for를 안 부름: auto_attack.gd tick·_melee — 그래서 ①과 같아야 함)
##  ③ 걸으며 탭 (손 평타마다 slow_for(swing_slow_time, swing_move_mult), auto_attack.gd 188과 같은 줄을 봇 탭 간격 0.2초마다)
##  ④ 누른 채 걷기 (누른 첫 0.2초 press_walk_mult = 기 모으기 charge_scaling.press_walk, skill_flow.gd 140; 그 뒤 모으기면 걷기 잠금 139)
## 손 계산 (순신 ③): 0.2초마다 0.15초 × 0.35 + 0.05초 × 1 → (0.0525 + 0.05) / 0.2 = 0.51.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const TICKS := 60
const TAP_GAP := 0.2


func _player(id: String) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id) as HeroData
	p.apply_hero(p.hero)
	add_child(p)
	p.set_physics_process(false)
	return p


## 영웅의 실제 길에서 한 번 치거나 던질 때 거는 느려짐 [초, 배율]. auto = 자동 평타 (근접이면 없음).
static func slow_of(h: HeroData, auto: bool) -> Array:
	var s := h.attack if h.attack else BasicAttackData.new()
	var throws := (h.kit != null and h.kit.ranged_taps) if not auto else not s.use_melee
	if throws:
		return [s.throw_face_time, s.throw_move_mult] if s.throw_face_time > 0.0 and s.throw_move_mult < 1.0 else [0.0, 1.0]
	return [0.0, 1.0] if auto else [s.swing_slow_time, s.swing_move_mult]


## 1초 걸은 거리 / move_speed. gap 초마다 sl = [초, 배율] 느려짐 (0이면 없음), press = 처음 0.2초 누름 배율.
func _walk(p: Player, sl: Array, gap: float, press: float) -> float:
	p.set_move_input(Vector2.RIGHT)
	var dist := 0.0
	var since_tap := gap
	for i in TICKS:
		if float(sl[0]) > 0.0 and since_tap >= gap:
			p.slow_for(float(sl[0]), float(sl[1]))
			since_tap = 0.0
		p.press_walk_mult = press if press < 1.0 and i * DT < 0.2 else 1.0
		dist += p.compute_velocity(DT).length() * DT
		since_tap += DT
	return dist / (p.move_speed * TICKS * DT)


func _press_of(id: String) -> float:
	var h := load("res://data/heroes/%s.tres" % id) as HeroData
	var cs: ChargeScaling = h.kit.charge.charge_scaling if h.kit and h.kit.charge and h.kit.charge.charge_scaling else ChargeScaling.new()
	return clampf(cs.press_walk, ChargePlant.PRESS_WALK_MIN, 1.0)


func test_walk_speed_table() -> void:
	for id: String in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var s := h.attack if h.attack else BasicAttackData.new()
		var free := _walk(_player(id), [0.0, 1.0], 1.0, 1.0)
		var sa := slow_of(h, true)
		var auto := _walk(_player(id), sa, s.ranged_interval, 1.0)
		var st := slow_of(h, false)
		var taps := _walk(_player(id), st, TAP_GAP, 1.0)
		var pr := _press_of(id)
		var press := _walk(_player(id), [0.0, 1.0], 1.0, pr)
		print("[walk-speed] %s move_speed %.0f: free %.3f | auto-attack-reach %.3f (%s) | walk+tap(0.2s) %.3f (%s slow %.2fs x%.2f) | press-hold first 1s %.3f (first 0.2s x%.2f, then charge lock) " % [
			id, h.move_speed, free, auto, "throw every %.2fs, %.2fs x%.2f" % [s.ranged_interval, sa[0], sa[1]] if float(sa[0]) > 0.0 else "melee auto: no slow",
			taps, "throw" if h.kit and h.kit.ranged_taps else "melee", st[0], st[1], press, pr])
		assert_float(free).is_greater(0.95)
		assert_float(taps).is_less_equal(free)


func test_hand_check_yi_taps() -> void:
	var taps := _walk(_player("yi_sun_sin"), slow_of(load("res://data/heroes/yi_sun_sin.tres") as HeroData, false), TAP_GAP, 1.0)
	assert_float(taps).is_between(0.45, 0.58)  # 손 계산 0.51 (가속·감속 몫 조금)


## 세종 던지는 탭은 근접 휘두름 느려짐(×0.35)이 아니라 던지기 느려짐(×0.9)만 (12-22 고침: 처음 표의 0.347은 근접 길로 잘못 잼).
func test_sejong_throw_tap_not_swing_slowed() -> void:
	var h := load("res://data/heroes/sejong.tres") as HeroData
	var sl := slow_of(h, false)
	assert_float(float(sl[1])).is_equal(h.attack.throw_move_mult)
	assert_float(_walk(_player("sejong"), sl, TAP_GAP, 1.0)).is_greater(0.85)
