extends GdUnitTestSuite
## 시험판 9 "끌려가다 때리면 캔슬되네 개구리": 혀 끌기(Player.apply_control)가 영웅 공격의 앞당김·반동(apply_recoil)과
## 같은 칸을 써서 공격하면 남은 끌림이 덮어써졌다. 이제 끌림은 CcGuard.pull 칸 — 공격해도 끝까지 끌린다.

const DT := 1.0 / 60.0


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	return p


func _travel(p: Player, seconds: float, lunge_at: float = -1.0) -> Vector2:
	var pos := Vector2.ZERO
	var t := 0.0
	var lunged := false
	while t < seconds:
		t += DT
		if lunge_at >= 0.0 and not lunged and t >= lunge_at:
			lunged = true
			p.apply_recoil(Vector2(0, -20), 0.1)  # 영웅 공격 앞당김 (끌리는 쪽과 다른 방향)
		pos += p.compute_velocity(DT) * DT
	return pos


func test_attack_during_pull_does_not_cancel_it() -> void:
	var plain := _player()
	assert_bool(plain.apply_control(self, Vector2(200, 0), 0.3)).is_true()
	var full := _travel(plain, 0.5)
	var hit := _player()
	assert_bool(hit.apply_control(self, Vector2(200, 0), 0.3)).is_true()
	var with_attack := _travel(hit, 0.5, 0.08)  # 끌리는 중 공격
	assert_float(full.x).is_equal_approx(200.0, 1.0)
	assert_float(with_attack.x).is_equal_approx(full.x, 1.0)  # 끌림 거리 그대로 (예전엔 공격 순간 끊겼다)
	assert_float(with_attack.y).is_less(-1.0)  # 공격 앞당김도 함께 (더해진다)


func test_halt_drops_the_pull() -> void:
	var p := _player()
	p.apply_control(self, Vector2(200, 0), 0.3)
	_travel(p, 0.1)
	p.halt()
	assert_bool(p.cc_guard.pulling()).is_false()
	assert_float(_travel(p, 0.3).x).is_equal_approx(0.0, 0.5)
