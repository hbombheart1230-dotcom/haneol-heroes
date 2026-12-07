extends GdUnitTestSuite
## 맞는 순간 한 박자 (HurtBeat·HurtFeelData, 메인 12-08): 멈춤 + 맞은 반대쪽 밀림 + 움찔, 연속 피격 간격. 숫자는 데이터에서 읽는다.

const DT := 1.0 / 60.0


func before_test() -> void:
	GameTime.reset_all()  # 앞 묶음이 남긴 멈춤 묶기(merge_gap)가 이 멈춤을 삼키지 않게


func after_test() -> void:
	GameTime.reset_all()


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	var v := Node2D.new()
	v.name = "PlayerView"
	p.add_child(v)
	add_child(p)
	p.set_physics_process(false)
	return p


func _src(at: Vector2) -> Node2D:
	var n: Node2D = auto_free(Node2D.new())
	add_child(n)
	n.global_position = at
	return n


func test_data_file() -> void:
	var d := HurtFeelData.get_default()
	assert_float(d.stop).is_equal_approx(0.06, 0.0001)
	assert_float(d.gap).is_greater(d.stop)
	assert_float(d.push_px).is_greater(0.0)
	assert_float(d.flinch_time).is_greater(0.0)


func test_away_from_source_or_back() -> void:
	var p := _player()
	p.global_position = Vector2(100, 100)
	assert_vector(HurtBeat.away_dir(p, _src(Vector2(40, 100)))).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)
	p.facing = Vector2.UP
	assert_vector(HurtBeat.away_dir(p, null)).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)


func test_stop_push_and_gap() -> void:
	var p := _player()
	var d := HurtFeelData.get_default()
	var s := _src(p.global_position + Vector2(-50, 0))
	assert_bool(p.hurt_beat.fire(p, s, 1000)).is_true()
	assert_bool(GameTime.is_stopped()).is_true()
	assert_float(p.compute_velocity(DT).x).is_greater(0.0)  # 맞은 반대쪽(오른쪽)으로
	var gap_ms := int(d.gap * 1000.0)
	assert_bool(p.hurt_beat.fire(p, s, 1000 + gap_ms - 1)).is_false()  # 연속 피격: 간격 안
	assert_int(p.hurt_beat.count).is_equal(1)
	assert_bool(p.hurt_beat.fire(p, s, 1000 + gap_ms)).is_true()
	assert_int(p.hurt_beat.count).is_equal(2)


func test_push_total_matches_data() -> void:
	var p := _player()
	var d := HurtFeelData.get_default()
	p.hurt_beat.fire(p, _src(p.global_position + Vector2(0, -40)), 5000)
	var pos := Vector2.ZERO
	var t := 0.0
	while t < d.push_time + 0.2:
		t += DT
		pos += p.compute_velocity(DT) * DT
	assert_float(pos.y).is_equal_approx(d.push_px, 1.0)  # 위에서 맞아 아래로


func test_no_push_while_pulled() -> void:
	var p := _player()
	p.cc_guard.pull(Vector2(-90, 0), 0.3)
	p.hurt_beat.fire(p, _src(p.global_position + Vector2(-50, 0)), 5000)
	assert_float(p.compute_velocity(DT).x).is_less(0.0)  # 끌림 그대로, 반대로 안 밀림


## 피해 뒤에 걸린 끌림(혀)은 제 거리 그대로: 작은 밀림이 깎지 않는다 (독립 검토 fa634e6d).
func test_pull_after_hit_keeps_full_distance() -> void:
	var p := _player()
	p.hurt_beat.fire(p, _src(p.global_position + Vector2(-50, 0)), 5000)
	p.cc_guard.pull(Vector2(-90, 0), 0.25)
	var pos := Vector2.ZERO
	var t := 0.0
	while t < 0.5:
		t += DT
		pos += p.compute_velocity(DT) * DT
	assert_float(pos.x).is_equal_approx(-90.0, 1.0)


func test_dash_drops_hurt_push() -> void:
	var p := _player()
	p.hurt_beat.fire(p, _src(p.global_position + Vector2(-50, 0)), 5000)
	p.compute_velocity(DT)
	p._dash_time_left = 0.05  # 내닫기 중
	p.compute_velocity(DT)
	assert_float(p._recoil_left).is_equal(0.0)


func test_hit_fires_beat_once_per_gap() -> void:
	var p := _player()
	p.health.max = 100
	p.health.current = 100
	p.apply_hit(10)
	assert_int(p.hurt_beat.count).is_equal(1)
	p._hurt_cd = 0.0
	p._hurt_total = 0.0
	p.apply_hit(10)  # 같은 순간 또 맞음 → 간격 안
	assert_int(p.hurt_beat.count).is_equal(1)


func test_flinch_leans_away_then_returns() -> void:
	var p := _player()
	var r: HeroCcReact = auto_free(HeroCcReact.new())
	r.player = p
	add_child(r)
	r._process(DT)  # 붙음
	var view := p.get_node("PlayerView") as Node2D
	p.hurt_beat.fire(p, _src(p.global_position + Vector2(-50, 0)), 9000)
	var d := HurtFeelData.get_default()
	var peak := 0.0
	var peak_x := 0.0
	var t := 0.0
	while t < d.flinch_time + 0.1:
		t += DT
		r._process(DT)
		peak = maxf(peak, view.rotation)
		peak_x = maxf(peak_x, view.position.x)
	assert_float(peak).is_greater(deg_to_rad(d.flinch_deg) * 0.8)  # 왼쪽에서 맞아 오른쪽으로 기움
	assert_float(peak_x).is_greater(d.flinch_px * 0.8)
	assert_float(view.rotation).is_equal(0.0)
	assert_vector(view.position).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.001)
