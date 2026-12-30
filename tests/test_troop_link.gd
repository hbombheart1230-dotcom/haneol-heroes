extends GdUnitTestSuite
## 합이 보이게 (TroopLink, 메인 12-22 둘째 판): 북잡이 머리 위 북 표시 + 한산 조총 줄이 북 첫 박에 겨누고 마지막 박에 쏨.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const LINE := preload("res://data/formations/hansan_gunner_line.tres")

var player: Player
var sp: EnemySpawner
var now := 0.0


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	await get_tree().process_frame  # 예고 층이 다음 틀에 붙는다 (RangedTelegraphLayer) — 그 뒤에 치움
	sp.formations.clear()
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()


func _spawn(d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	e.set_physics_process(false)
	return e


func _drum(at := Vector2(0, -200)) -> DrumVolley:
	var v := _spawn(DRUMMER, at).get_node("DrumVolley") as DrumVolley
	v.set_physics_process(false)
	return v


## 북을 n째 박자까지 (북잡이만 굴린다).
func _until(v: DrumVolley, n: int) -> void:
	for i in 400:
		now += 0.05
		if v.tick(0.05) == n:
			return


## 첫 박 뒤 줄이 겨눔을 시작할 때까지 북과 줄을 함께 굴린다.
func _roll(v: DrumVolley, b: FormationBrain) -> bool:
	for i in 20:
		now += 0.05
		v.tick(0.05)
		b.tick(0.05)
		if _winding(b) > 0:
			return true
	return false


## 다 모여 겨눔 차례(AIM)에 선 조총 줄.
func _line_at_aim() -> FormationBrain:
	var b := FormationBrain.new(LINE, sp, Vector2(0, -300), Vector2.DOWN)
	for i in LINE.count:
		b.join(_spawn(LINE.member, b.slot_point(i)), i)
	sp.formations.append(b)
	for i in 400:
		now += 0.05
		b.tick(0.05)
		if b.cycle.phase == FormationCycle.Phase.AIM:
			return b
	return b


func _winding(b: FormationBrain) -> int:
	return b.alive().filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP).size()


## 모든 버퍼 표시 그림이 있고, 적 id가 실제 자료와 맞는다. 북을 치는 적은 모두 표시가 있다 (옛 먹 고리를 갈음).
func test_every_drummer_and_mark_is_real() -> void:
	var marks := TroopLink.data().marks
	for id: StringName in marks:
		assert_object(marks[id]).override_failure_message("%s 그림" % id).is_not_null()
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_str(String(d.id)).is_equal(String(id))
	for f in DirAccess.get_files_at("res://data/enemies"):
		if f.ends_with(".tres"):
			var d := load("res://data/enemies/" + f) as EnemyData
			if d and d.drum_volley:
				assert_bool(marks.has(d.id)).override_failure_message("%s 북 표시 없음" % d.id).is_true()


func test_mark_floats_grows_on_beat_and_snaps_in_two() -> void:
	var v := _drum()
	var m := BufferMark.of(v.drummer)
	assert_object(m).is_not_null()
	m._process(0.2)
	assert_bool(m.visible).is_true()
	var small := m.scale.x
	BufferMark.beat(v.drummer)
	m._process(TroopLink.data().pulse_time * 0.5)
	assert_float(m.scale.x).is_greater(small * 1.2)
	v.drummer._stun_left = 1.0
	v.tick(0.05)
	v.tick(0.05)
	assert_bool(m.is_broken()).is_true()
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is BufferMark.Half).size()).is_equal(2)  # 한 번만, 두 조각
	v.drummer._stun_left = 0.0
	_until(v, 1)
	assert_bool(m.is_broken()).is_false()  # 다시 치면 새로 뜬다


func test_soldiers_have_no_mark() -> void:
	assert_object(BufferMark.attach(_spawn(SOLDIER, Vector2.ZERO))).is_null()


func test_line_aims_on_first_beat_and_fires_with_the_last() -> void:
	var v := _drum()
	var b := _line_at_aim()
	assert_bool(b.drum.mutes()).is_true()  # 북소리는 북잡이 한 곳에서만
	_until(v, 1)
	b.tick(0.05)
	assert_int(_winding(b)).is_equal(0)  # 첫 박: 무릎 꿇기
	assert_bool((b.alive()[0] as Enemy).has_meta(&"pose")).is_true()
	assert_bool(_roll(v, b)).is_true()
	assert_int(_winding(b)).is_equal(LINE.count)  # 무리 차례 없이 모두 같은 순간
	var a := (b.alive()[0] as Enemy).attack
	var land := now + a.windup_left()
	_until(v, v.data.beats)
	assert_float(absf(now - land)).is_less(0.11)
	assert_float(a._windup_total).is_equal_approx(TellShowData.get_default().windup_for(a.data, a.tell_level), 0.001)  # 예고 길이 그대로


func test_only_one_line_per_beat() -> void:
	var v := _drum()
	var b := _line_at_aim()
	var c := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	c.tick(0.05)
	_roll(v, b)
	c.tick(0.05)
	assert_int(mini(_winding(b), _winding(c))).is_equal(0)


func test_solo_volley_fits_between_drums() -> void:
	# until_first, since_last, solo_len, reload, roll, quiet
	assert_bool(FormationDrum.fits(5.0, 3.0, 2.05, 2.4, 1.0, 2.0)).is_true()
	assert_bool(FormationDrum.fits(4.0, 3.0, 2.05, 2.4, 1.0, 2.0)).is_false()  # 다음 첫 박에 장전이 안 끝남
	assert_bool(FormationDrum.fits(8.0, 1.0, 2.05, 2.4, 1.0, 2.0)).is_false()  # 마지막 박 바로 뒤
	assert_bool(FormationDrum.fits(0.0, 9.0, 2.05, 2.4, 1.0, 2.0)).is_false()  # 북 치는 중


func test_broken_drum_drops_the_aim_and_scatters() -> void:
	var v := _drum()
	var b := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	assert_bool(_roll(v, b)).is_true()
	v.drummer.health.kill()
	b.tick(0.05)
	assert_int(_winding(b)).is_equal(0)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.RELOAD)
	for e: Enemy in b.alive():
		assert_float(e.knockback.length()).is_greater(50.0)
	var t := 0.0
	while _winding(b) == 0 and t < 12.0:  # 북이 없으면 제 박자로
		now += 0.05
		t += 0.05
		b.tick(0.05)
	assert_int(_winding(b)).is_greater(0)
	assert_float(t).is_greater_equal(LINE.reload_time)


func test_short_hit_stop_keeps_the_line() -> void:
	var v := _drum()
	var b := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	assert_bool(_roll(v, b)).is_true()
	v.drummer._freeze_left = 0.1
	b.tick(0.05)
	assert_int(_winding(b)).is_equal(LINE.count)


## 북과 줄은 같은 규칙으로 끊긴다 (Codex 12-23): 짧은 맞아 멈춤은 북도 줄도 이어 가서, 마지막 박과 발사가 그대로 맞는다.
func test_short_hit_stop_keeps_drum_and_line_together() -> void:
	var v := _drum()
	var b := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	v.drummer._freeze_left = 0.1
	assert_bool(_roll(v, b)).is_true()
	var land := now + (b.alive()[0] as Enemy).attack.windup_left()
	assert_bool(v.broken).is_false()
	_until(v, v.data.beats)
	assert_float(absf(now - land)).is_less(0.11)


## 긴 얼음은 둘 다 끊는다: 북은 처음부터, 줄은 겨눔을 푼다. 풀려 짧게 남은 동안에도 북은 처음부터 다시 센다.
func test_long_freeze_cuts_drum_and_line_together() -> void:
	var v := _drum()
	var b := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	assert_bool(_roll(v, b)).is_true()
	v.drummer._freeze_left = 0.6
	v.tick(0.05)
	b.tick(0.05)
	assert_bool(v.broken).is_true()
	assert_int(_winding(b)).is_equal(0)
	v.drummer._freeze_left = 0.1
	_until(v, 1)
	assert_int(v._beat).is_equal(1)


func test_waiting_line_keeps_up_with_the_hero() -> void:
	var v := _drum()
	var b := _line_at_aim()
	v._wait = 0.5  # 곧 북: 제 박자는 기다린다
	b._aiming = []
	b.cycle.aim_now()
	b.tick(0.05)
	assert_bool(b.drum.waiting).is_true()
	player.global_position = Vector2(0, 700)
	var far := b.anchor.distance_to(player.global_position)
	for i in 60:
		now += 0.05
		b.tick(0.05)
	assert_float(b.anchor.distance_to(player.global_position)).is_less(far - 50.0)


func test_line_without_a_drum_keeps_its_own_rhythm() -> void:
	var b := _line_at_aim()
	assert_int(_winding(b)).is_greater(0)
	assert_bool(b.drum.mutes()).is_false()


## 일제 사격 한 덩어리 예고 = 탄이 지나가는 폭: 안쪽 끝은 맞는 자리, 바깥은 어느 탄에도 안 맞는 자리.
func test_fan_edges_are_the_real_shot_width() -> void:
	var from := PackedVector2Array()
	var dirs := PackedVector2Array()
	var hero := Vector2(30, 300)
	for i in 10:
		from.append(Vector2((i % 4) * 84.0 - 126.0, -(i / 4) * 70.0))
		dirs.append((hero - from[i]).normalized())
	var f := VolleyFan.extents(from, dirs, 650.0, 36.0)
	assert_bool(f.is_empty()).is_false()
	var side := (f["dir"] as Vector2).orthogonal()
	var last := float((f["rows"].back() as Array)[0])
	for r: Array in f["rows"]:
		if float(r[0]) < float(f["front"]) or float(r[0]) > last - 80.0:  # 사수들 사이·탄이 하나씩 끝나는 끝자락은 뺌
			continue
		var mid := (f["base"] as Vector2) + (f["dir"] as Vector2) * float(r[0])
		assert_float(_nearest(from, dirs, mid + side * (float(r[1]) - 4.0))).is_greater(36.0)  # 바깥은 안전
		assert_float(_nearest(from, dirs, mid + side * (float(r[2]) + 4.0))).is_greater(36.0)
		assert_float(_nearest(from, dirs, mid + side * (float(r[1]) + 4.0))).is_less(38.0)  # 가장자리 바로 안은 맞음
		assert_float(_nearest(from, dirs, mid + side * (float(r[2]) - 4.0))).is_less(38.0)


func _nearest(from: PackedVector2Array, dirs: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in from.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, from[i], from[i] + dirs[i] * 650.0)))
	return best


func test_only_the_drum_volley_is_one_shape() -> void:
	var v := _drum()
	var b := _line_at_aim()
	_until(v, 1)
	b.tick(0.05)
	assert_bool(b.together).is_false()
	assert_bool(_roll(v, b)).is_true()
	assert_bool(b.together).is_true()
	v.drummer.health.kill()
	b.tick(0.05)
	assert_bool(b.together).is_false()


## 북에 맞추는 줄: 한산·노량 조총 줄 (노량은 북 신호수가 치는 2물결, 메인 12-22). 노량 북 신호수에도 같은 길로 맞는다.
func test_noryang_line_follows_the_signal_drum() -> void:
	var line := load("res://data/formations/noryang_gunner_line.tres") as FormationData
	assert_bool(line.on_drum).is_true()
	var e := _spawn(load("res://data/enemies/ny_drum_signal.tres") as EnemyData, Vector2(0, -200))
	var v := e.get_node("DrumVolley") as DrumVolley
	v.set_physics_process(false)
	var b := FormationBrain.new(line, sp, Vector2(0, -300), Vector2.DOWN)
	for i in line.count:
		b.join(_spawn(line.member, b.slot_point(i)), i)
	sp.formations.append(b)
	for i in 400:
		now += 0.05
		b.tick(0.05)
		if b.cycle.phase == FormationCycle.Phase.AIM:
			break
	_until(v, 1)
	b.tick(0.05)
	assert_bool(_roll(v, b)).is_true()
	assert_int(_winding(b)).is_equal(line.count)
