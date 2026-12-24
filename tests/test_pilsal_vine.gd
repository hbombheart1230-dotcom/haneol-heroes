extends GdUnitTestSuite
## 묵포공 필살 답 '덩굴 그리기' (12-23): 길이 늘 걸을 만하고, 네 영웅이 걸어서 다 긋고, 저절로는 안 풀린다.

const HEROES: Array[String] = ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]
const VIEW := Rect2(-260, -350, 520, 700)  # 세로 화면에서 보이는 전장 (단추·띠 뺀 안쪽)
const DT := 1.0 / 60.0


func _data() -> PilsalAnswerData:
	return load("res://data/combat/pilsal_answer/mukpo_vine.tres")


func _run(path: PackedVector2Array, d: PilsalAnswerData) -> PilsalVineAnswer:
	var r := PilsalVineAnswer.new()
	r.data = d
	r.lay(path)
	return r


func _space(boss: Vector2) -> PilsalPushPlan.Space:
	var s := PilsalPushPlan.Space.new()
	s.boss = boss
	s.boss_r = 46.0
	return s


## 영웅이 대장에 붙어 치던 자리들 (대장이 화면 여러 곳에).
func _spots() -> Array:
	var out := []
	for boss: Vector2 in [Vector2(0, -150), Vector2(150, -60), Vector2(-170, 120), Vector2(0, 0), Vector2(60, 200), Vector2(-200, -250)]:
		for deg in range(0, 360, 60):
			out.append([boss, boss + Vector2.from_angle(deg_to_rad(deg)) * 110.0])
	return out


func test_frame_uses_the_vine() -> void:
	var f := (load("res://data/enemies/mukpodo_squirrel.tres") as EnemyData).boss_feel.frame
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.VINE)
	assert_str(f.pilsal_answer.hint).is_equal("덩굴을 따라 걸어라")


func test_path_is_walkable_and_long_enough() -> void:
	var d := _data()
	var slow := 0
	for mode in 3:
		for at: Array in _spots():
			var t0 := Time.get_ticks_usec()
			var p := PilsalVinePath.make(at[1], at[0], d.vine_length(mode), d.vine_boss_gap, VIEW, _space(at[0]))
			slow = maxi(slow, Time.get_ticks_usec() - t0)
			var why := "%d %s" % [mode, at]
			assert_int(PilsalVinePath.bad_count(p, at[0], d.vine_boss_gap, VIEW, _space(at[0]))).override_failure_message(why).is_less_equal(2)  # 한두 마디가 대장에게 조금 가까운 것은 괜찮다 (폭 75 안이라 채워진다)
			assert_float((p.size() - 1) * PilsalVinePath.STEP).override_failure_message(why).is_between(d.vine_length(mode) * 0.8, d.vine_length(mode) + 1.0)
			assert_float(p[0].distance_to(at[1])).override_failure_message(why).is_less(340.0)
			assert_float(p[0].distance_to(at[1])).override_failure_message(why).is_less_equal(p[-1].distance_to(at[1]) + 0.1)
			for i in range(1, p.size()):
				assert_float(p[i].distance_to(p[i - 1])).override_failure_message(why).is_less(PilsalVinePath.STEP * 1.05)
	print("[vine] 가장 오래 걸린 길 찾기 %.2f ms" % (slow / 1000.0))


## 진짜 묵포도 전장 세 구역 가장자리에서도 걸을 수 있는 길.
func test_path_on_the_real_stage() -> void:
	var d := _data()
	var stage: Resource = load("res://data/stages/mukpodo_garden.tres")
	var areas: Array[PackedVector2Array] = []
	_areas(stage, areas, 0)
	assert_int(areas.size()).is_greater(0)
	for area in areas:
		var box := Rect2(area[0], Vector2.ZERO)
		for v in area:
			box = box.expand(v)
		for gx in 4:
			for gy in 5:
				var hero := box.position + box.size * Vector2((gx + 0.5) / 4.0, (gy + 0.5) / 5.0)
				if not WalkArea.contains(area, hero):
					continue
				var boss := WalkArea.clamp_point(area, hero + Vector2(70, -90))
				var s := _space(boss)
				s.area = area
				var view := Rect2(hero + VIEW.position, VIEW.size)
				var p := PilsalVinePath.make(hero, boss, d.vine_length(0), d.vine_boss_gap, view, s)
				assert_int(PilsalVinePath.bad_count(p, boss, d.vine_boss_gap, view, s)).override_failure_message("%s %s 길이 %d" % [hero, boss, p.size()]).is_less_equal(3)


func _areas(r: Resource, out: Array[PackedVector2Array], depth: int) -> void:
	if r == null or depth > 3:
		return
	for p in r.get_property_list():
		var v: Variant = r.get(p["name"])
		if p["name"] == "walk_area" and v is PackedVector2Array and (v as PackedVector2Array).size() > 2:
			out.append(v)
		elif v is Resource and v != r and not (v is Script):
			_areas(v, out, depth + 1)
		elif v is Array:
			for x: Variant in v:
				if x is Resource:
					_areas(x, out, depth + 1)


## 알아채고 0.6초 뒤 걸어서만 (가까운 끝부터 안 찬 데로): 네 영웅 모두 세 난이도 창 안에. 집 영웅(사임당) 보통은 1초 넘게 남는다.
func test_every_hero_can_walk_it() -> void:
	var d := _data()
	for h in HEROES:
		var speed := (load("res://data/heroes/%s.tres" % h) as HeroData).move_speed
		for mode in 3:
			var least := INF
			for at: Array in _spots():
				var r := _run(PilsalVinePath.make(at[1], at[0], d.vine_length(mode), d.vine_boss_gap, VIEW, _space(at[0])), d)
				least = minf(least, d.time_for(mode) - _walk_it(r, at[1], speed))
			print("[vine] %s 난이도 %d 가장 적게 남은 시간 %.2f초" % [h, mode, least])
			assert_float(least).override_failure_message("%s %d" % [h, mode]).is_greater(1.0 if mode == 0 else 0.4)


## 접는 폰 안쪽처럼 넓은 화면에서 영웅이 가장자리에 몰려 있어도 가장 짧은 창 안에 긋는다 (12-23 검토: 멀리서 시작해 못 긋던 자리).
func test_wide_screen_keeps_the_vine_near() -> void:
	var d := _data()
	var speed := (load("res://data/heroes/shin_saimdang.tres") as HeroData).move_speed
	var wide := Rect2(-850, -620, 1700, 1240)
	var least := INF
	for gx in 5:
		for gy in 5:
			var hero := wide.position + wide.size * Vector2(gx / 4.0, gy / 4.0)
			for deg in range(0, 360, 90):
				var boss := (hero + Vector2.from_angle(deg_to_rad(deg)) * 130.0).clamp(wide.position, wide.end)
				if boss.distance_to(hero) < 60.0:
					continue
				var p := PilsalVinePath.make(hero, boss, d.vine_length(2), d.vine_boss_gap, wide, _space(boss))
				least = minf(least, d.time_for(2) - _walk_it(_run(p, d), hero, speed))
	print("[vine] 넓은 화면 지옥 가장 적게 남은 시간 %.2f초" % least)
	assert_float(least).is_greater(0.3)


func _walk_it(r: PilsalVineAnswer, from: Vector2, speed: float) -> float:
	var at := from
	var t := 0.6
	while r.share() < r.data.vine_enough and t < 20.0:
		var to := r.cells[0]
		if r.filled > 0:
			var near := INF
			for i in r.cells.size():
				if not r.inked[i] and at.distance_to(r.cells[i]) < near:
					near = at.distance_to(r.cells[i])
					to = r.cells[i]
		var next := at.move_toward(to, speed * DT)
		r.walk(at, next)
		at = next
		t += DT
	return t


## 대장 둘레를 떠돌며 아무 쪽으로나 내닫는 손: 보통 창(10초) 안에 한 번도 못 푼다.
func test_wandering_does_not_solve_it() -> void:
	var most := _wander_most(_data())
	print("[vine] 떠도는 손이 가장 많이 채운 몫 %.2f" % most)
	assert_float(most).is_less(_data().vine_enough)  # 대장 둘레만 도는 가장 나쁜 자리에서도 (진짜 판에서 패는 손·떠도는 손 48번은 0번 풀림, tools/sim/pilsal_accident 12-23)


func test_probe_widths() -> void:
	for w in [50.0, 60.0, 65.0, 70.0, 75.0]:
		var d := _data().duplicate() as PilsalAnswerData
		d.vine_width = w
		print("[probe] width %.0f time %.1f most %.3f" % [w, d.time, _wander_most(d)])


func _wander_most(d: PilsalAnswerData) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var most := 0.0
	for at: Array in _spots():
		var r := _run(PilsalVinePath.make(at[1], at[0], d.vine_length(0), d.vine_boss_gap, VIEW, _space(at[0])), d)
		var p: Vector2 = at[1]
		var side := 1.0
		for f in int(d.time / DT):
			if f % 90 == 0:
				side = 1.0 if rng.randf() < 0.5 else -1.0
				p = (p + Vector2.from_angle(rng.randf() * TAU) * 240.0).clamp(VIEW.position, VIEW.end)  # 내닫기: 건너뛴 데는 안 참
			var off := p - (at[0] as Vector2)
			var next := p + (off.orthogonal().normalized() * side - off.normalized() * clampf((off.length() - 200.0) / 80.0, -1.0, 1.0)).normalized() * 360.0 * DT
			r.walk(p, next)
			p = next
		most = maxf(most, r.share())
	return most


func test_either_end_and_broken_off_strokes_count() -> void:
	var d := _data()
	var line := PackedVector2Array()
	for i in 41:
		line.append(Vector2(i * 24.0, 0))
	var r := _run(line, d)
	r.walk(line[40], line[25])  # 먼 끝에서 시작
	r.walk(Vector2(500, 400), Vector2(300, 400))  # 멀리 벗어나 걸음
	var part := r.filled
	assert_int(part).is_between(15, 19)
	assert_int(r.walk(line[0] + Vector2(0, 50), line[24] + Vector2(0, 50))).is_greater(20)  # 다시 이어서, 조금 벗어나도
	assert_float(r.share()).is_greater_equal(d.vine_enough)
	assert_bool(PilsalVineAnswer.inks(line[0], line[1], Vector2(24, d.vine_width + 1.0), d.vine_width)).is_false()
