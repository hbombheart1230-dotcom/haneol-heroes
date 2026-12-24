extends PilsalWindowRig
## 죽림공 "대나무 뒤에 숨어 있는데 죽림공이 이동해서 풀리고 다시 안 걸려. 필살기는 예고가 안 보여, 카운트도" (사용자 12-24):
## 글대로 숨으면 바로 걸린다 · 보통은 안 돌아선다 · 어려움부터는 알리고 돌되 숨은 영웅 앞에서는 안 돈다 · 못 푼 필살도 삼·이·일을 센다.

const Hands := preload("res://tools/sim/pilsal_know_hands.gd")
const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]


func _mantis() -> EnemyData:
	return load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData


func _start(mode: int) -> Enemy:
	var b := _open(_mantis(), false, false)
	b.difficulty_mode = mode
	_arm(b)
	return b


func _walk(to: Vector2, speed: float) -> void:
	player.global_position = player.global_position.move_toward(to, speed * DT)


## 글대로 "대숲 뒤에 숨어라": 0.6초 읽고, 걸어서 대숲 뒤로 가 가만히 선다. 네 영웅 · 세 난이도 모두 숨고 0.6초 남짓이면 낫이 박힌다.
func test_hiding_as_told_catches_him_right_away() -> void:
	for id: String in HEROES:
		var speed := (load("res://data/heroes/%s.tres" % id) as HeroData).move_speed
		for mode in 3:
			var b := _start(mode)
			var a := PilsalLureAnswer.of(b)
			var from := now
			var hid_at := INF
			for i in 60 * 8:
				if a.caught >= 0 or PilsalLureAnswer.of(b) == null:
					break
				if now - from > 0.6:
					_walk(Hands._lure(a, player), speed)
				_step(b)
				if a.hid >= 0 and hid_at == INF:
					hid_at = now
				elif a.hid < 0:
					hid_at = INF
			assert_bool(a.caught >= 0).override_failure_message("%s 난이도 %d: 숨었는데 안 걸림" % [id, mode]).is_true()
			assert_float(now - hid_at).override_failure_message("%s 난이도 %d" % [id, mode]).is_less(a.data.lure_stand + 0.15)
			_drop()


## 붙어 패는 손: 대장 곁을 돌며 때때로 아무 쪽으로나 200px 튀었다 돌아온다. 대숲 뒤를 지나도 안 걸린다.
func test_a_brawling_hand_never_sets_it_off() -> void:
	for seed_i in 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + seed_i
		var b := _start(0)
		var a := PilsalLureAnswer.of(b)
		var ang := rng.randf() * TAU
		var out := 0.0
		for i in 60 * 6:
			if PilsalLureAnswer.of(b) == null or b.has_meta(BossPilsalAnswer.SURE):
				break
			if i % 75 == 74:
				out = 220.0
				ang = rng.randf() * TAU
			out = move_toward(out, 0.0, 340.0 * DT)
			ang += 0.8 * DT
			player.global_position = a.home + Vector2.from_angle(ang) * (115.0 + out)
			_step(b)
			assert_int(a.caught).override_failure_message("씨앗 %d, %.1f초" % [seed_i, i * DT]).is_equal(-1)
		_drop()


func test_normal_never_turns_and_hard_warns_first() -> void:
	for mode in 3:
		var b := _start(mode)
		var a := PilsalLureAnswer.of(b)
		var home := a.home
		var warned := 0.0
		var moved := false
		player.global_position = home + Vector2(0, -100)
		for i in 60 * 6:
			if PilsalLureAnswer.of(b) == null or b.has_meta(BossPilsalAnswer.SURE):
				break
			_step(b)
			if a.turning() > 0.0 and not moved:
				warned += DT
			if a.home.distance_to(home) > 1.0 and not moved:
				moved = true
				assert_float(warned).is_greater(0.5)
		assert_bool(moved).override_failure_message("난이도 %d" % mode).is_equal(mode > 0)
		_drop()


## 돌아설 때쯤 이미 숨어 있으면: 돌지 않고 그대로 낫이 박힌다.
func test_he_does_not_turn_away_from_a_hidden_hero() -> void:
	for lead: float in [0.5, 0.2, -0.2, -0.5]:  # 몸짓을 시작하기 앞·뒤
		var b := _start(2)
		var a := PilsalLureAnswer.of(b)
		var home := a.home
		player.global_position = home + Vector2(0, -100)
		while now < a.shift_at - a.data.lure_shift_warn - lead:
			_step(b)
		player.global_position = PilsalLureAnswer.hide_at(home, a.spots[0], a.data)
		for i in 60:
			if a.caught >= 0:
				break
			_step(b)
			assert_float(a.home.distance_to(home)).override_failure_message("%.1f" % lead).is_less(0.01)
		assert_bool(a.caught >= 0).override_failure_message("%.1f" % lead).is_true()
		_drop()


## 못 푼 필살: 까닭 글이 먼저, 그다음 삼·이·일. 마지막 타 앞에 '일'까지 다 뜬다 (열두 대장, 반격 답인 시마즈는 제 글).
func test_a_missed_finisher_still_counts_down() -> void:
	var seen_bosses := 0
	for d in _bosses():
		var b := _open(d, true)
		if PilsalCounterAnswer.on(b) or not BossPilsalAnswer.answering(b):
			_drop()
			continue
		var words: Array = []
		var from := b.attack.strikes
		for i in 60 * 40:
			player.health.current = player.health.max
			player.global_position = b.global_position + Vector2(0, 110)
			_step(b)
			var v := BigBeatCueView.of(b)
			var w: String = v.stagger_word if v else ""
			if b.has_meta(BossPilsalAnswer.MUST_HIT) and w != "" and (words.is_empty() or words[-1] != w):
				words.append(w)
			if b.has_meta(BossPilsalAnswer.FAIL) and not b.has_meta(BossPilsalAnswer.MUST_HIT):
				break
		if not b.has_meta(BossPilsalAnswer.FAIL):  # 저절로 풀린 답 (가만히 서기 등)은 여기서 안 봄
			_drop()
			continue
		seen_bosses += 1
		var told := BossPilsalAnswer.data_of(b).missed_text
		if told != "":
			assert_str(words[0]).override_failure_message("%s %s" % [d.id, words]).is_equal(told)
		assert_bool(words.any(func(w: String) -> bool: return w.begins_with("일"))).override_failure_message("%s: 셈이 안 뜸 %s (타 %d)" % [d.id, words, b.attack.strikes - from]).is_true()
		_drop()
	assert_int(seen_bosses).is_greater_equal(7)
