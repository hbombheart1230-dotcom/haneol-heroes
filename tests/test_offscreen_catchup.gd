extends GdUnitTestSuite
## 화면 밖 따라붙기 (OffscreenCatchup, 사용자 12-10): 판정 화면 밖에 delay초 넘게 있으면 빨리 걷고(졸병 1.8 / 원거리·단단한 적 2.5),
## 화면에 들어오면 평소 속도. 원거리는 화면 밖에서 거리 유지 고리에 서지 않고, 화면 가장자리에서는 밖으로 물러나지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ARCHER := preload("res://data/enemies/archer.tres")
const MELEE := preload("res://data/enemies/chaser.tres")
const ELITE := preload("res://data/enemies/waegun_elite.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")

var player: Player
var cam: Camera2D
var t := 0.0


func before_test() -> void:
	OffscreenCatchup.reset()
	t = 0.0
	EnemyAttack.clock = func() -> float: return t
	cam = Camera2D.new()
	cam.position_smoothing_enabled = false
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	var caster := SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = HERO.kit
	player.add_child(caster)
	add_child(player)
	player.global_position = Vector2.ZERO
	await get_tree().process_frame


func after_test() -> void:
	OffscreenCatchup.reset()
	EnemyAttack.clock = Callable()
	if is_instance_valid(cam):
		cam.queue_free()


func _rect() -> Rect2:
	return CameraView.rect(get_viewport())


func _enemy(data: EnemyData, pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.target = player
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	return e


## 틱마다(1/60초) list 모두에 mult를 물으며 시각을 to까지 굴린다. 반환: 마지막 배율들.
func _roll(list: Array, to: float) -> Array:
	var out := []
	while t < to - 0.0001:
		t = minf(t + 1.0 / 60.0, to)
		out = list.map(func(e: Enemy) -> float: return OffscreenCatchup.mult(e))
	return out


## 화면 위쪽 밖 (여유 넘어) 자리.
func _above(dx: float = 0.0) -> Vector2:
	return Vector2(_rect().get_center().x + dx, _rect().position.y - 200.0)


func test_data_values() -> void:
	var d := OffscreenCatchup.get_default()
	assert_bool(d.enabled).is_true()
	assert_float(d.delay).is_equal_approx(0.5, 0.001)
	assert_float(d.mult_normal).is_equal_approx(1.8, 0.001)
	assert_float(d.mult_ranged).is_equal_approx(2.5, 0.001)
	assert_float(d.mult_hard).is_equal_approx(2.5, 0.001)


func test_mult_after_delay_by_kind() -> void:
	var g := _enemy(MELEE, _above(-100))
	var a := _enemy(ARCHER, _above(0))
	var el := _enemy(ELITE, _above(100))
	var on := _enemy(MELEE, _rect().get_center() + Vector2(40, 40))
	for e: Enemy in [g, a, el, on]:
		assert_float(OffscreenCatchup.mult(e)).is_equal(1.0)  # 처음 본 순간은 평소
	assert_array(_roll([g, a, el, on], 0.3)).contains_exactly([1.0, 1.0, 1.0, 1.0])  # 아직 delay 전 (모두 틱마다 물음: 틈이 생기면 처음부터)
	var k := _roll([g, a, el, on], 0.6)
	assert_float(k[0]).is_equal_approx(1.8, 0.001)
	assert_float(k[1]).is_equal_approx(2.5, 0.001)
	assert_float(k[2]).is_equal_approx(2.5, 0.001)
	assert_float(k[3]).is_equal(1.0)  # 화면 안
	g.global_position = _rect().get_center()  # 들어오면 곧 평소, 시각 지움
	assert_float(OffscreenCatchup.mult(g)).is_equal(1.0)
	assert_bool(g.has_meta(OffscreenCatchup.SINCE)).is_false()


func test_exempt_and_hidden_stay_normal() -> void:
	var ex_data := MELEE.duplicate() as EnemyData
	ex_data.offscreen_exempt = true
	var fixed_data := MELEE.duplicate() as EnemyData
	fixed_data.move_speed = 0.0
	var ex := _enemy(ex_data, _above(-100))
	var fixed := _enemy(fixed_data, _above(0))
	var inv := _enemy(MELEE, _above(100))
	inv.phase_invuln = 5.0
	var chk := _enemy(MELEE, _above(200))  # 보스 틀 깨기 중: 제자리 (19.2 합치기)
	chk.set_meta(BossBreakCheck.UNTIL, EnemyAttack.now_sec() + 60.0)
	var fr := _enemy(MELEE, _above(300))  # 보스 틀 광폭 (울부짖음 뒤에도): 틀 속도만
	fr.set_meta(BossFrenzy.META, true)
	assert_array(_roll([ex, fixed, inv, chk, fr], 1.0)).contains_exactly([1.0, 1.0, 1.0, 1.0, 1.0])


func test_disabled_is_plain() -> void:
	var g := _enemy(MELEE, _above())
	OffscreenCatchup.get_default().enabled = false
	assert_array(_roll([g], 1.0)).contains_exactly([1.0])


func test_chase_faster_offscreen_not_teleport() -> void:
	var a := _enemy(ARCHER, _above())
	OffscreenCatchup.get_default().enabled = false
	var v0 := EnemySteer.chase(a, [])
	OffscreenCatchup.get_default().enabled = true
	var v1 := Vector2.ZERO
	while t < 0.6:
		t += 1.0 / 60.0
		v1 = EnemySteer.chase(a, [])
	assert_float(v1.length()).is_equal_approx(v0.length() * 2.5, 0.5)
	assert_float(v1.normalized().dot((player.global_position - a.global_position).normalized())).is_greater(0.99)  # 영웅 쪽으로 걸음
	assert_float(v1.length()).is_less(a.move_speed * 2.5 + 0.5)  # 걸음 (한 틀 순간이동 아님)


func test_ranged_does_not_back_out_of_screen() -> void:
	var r := _rect()
	var a := _enemy(ARCHER, Vector2(r.end.x - 20.0, r.get_center().y))  # 화면 안 오른쪽 가장자리
	player.global_position = a.global_position - Vector2(80, 0)  # 너무 가까움 → 원래는 오른쪽(밖)으로 물러남
	var v := EnemySteer.chase(a, [])
	assert_float(v.x).is_less_equal(0.01)


## 공격 등으로 한동안 안 물었으면(GAP) 밖에 있던 시간을 처음부터 (그 사이 화면에 들어왔을 수 있음, 독립 검토).
func test_gap_restarts_count() -> void:
	var g := _enemy(MELEE, _above())
	_roll([g], 0.4)
	t = 1.0  # 0.6초 안 물음
	assert_float(OffscreenCatchup.mult(g)).is_equal(1.0)
	assert_array(_roll([g], 1.3)).contains_exactly([1.0])
	assert_float(_roll([g], 1.6)[0]).is_equal_approx(1.8, 0.001)


## 원거리는 화면 안쪽 ranged_inset까지 와야 끝 (가장자리 바깥 띠에서 반쯤 보인 채 서지 않게).
func test_ranged_needs_inset_inside() -> void:
	var r := _rect()
	var edge := Vector2(r.get_center().x, r.position.y + 10.0)  # 화면 안 10px
	var a := _enemy(ARCHER, edge)
	var g := _enemy(MELEE, edge + Vector2(60, 0))
	var k := _roll([a, g], 0.7)
	assert_float(k[0]).is_equal_approx(2.5, 0.001)
	assert_float(k[1]).is_equal(1.0)


## 대형 가운데: 다가올 때만, delay 뒤, 구성원 종류 배율.
func test_anchor_mult() -> void:
	assert_float(OffscreenCatchup.anchor_mult(ARCHER, true, 0.6)).is_equal_approx(2.5, 0.001)
	assert_float(OffscreenCatchup.anchor_mult(MELEE, true, 0.6)).is_equal_approx(1.8, 0.001)
	assert_float(OffscreenCatchup.anchor_mult(ARCHER, false, 0.6)).is_equal(1.0)  # 물러날 땐 그대로
	assert_float(OffscreenCatchup.anchor_mult(ARCHER, true, 0.2)).is_equal(1.0)  # delay 전


## 원거리는 걸어 들어오는 등장 자리가 화면 가장자리 바로 밖 (12-10 ①), 근접은 물결 값 그대로.
func test_ranged_walk_in_margin_closer() -> void:
	assert_float(OffscreenCatchup.walk_in_margin(ARCHER, 60.0)).is_equal_approx(30.0, 0.001)
	assert_float(OffscreenCatchup.walk_in_margin(MELEE, 60.0)).is_equal_approx(60.0, 0.001)
	assert_float(OffscreenCatchup.walk_in_margin(ARCHER, 20.0)).is_equal_approx(20.0, 0.001)  # 물결이 더 가까우면 그대로
	OffscreenCatchup.get_default().enabled = false
	assert_float(OffscreenCatchup.walk_in_margin(ARCHER, 60.0)).is_equal_approx(60.0, 0.001)


## 제자리 대형은 가운데가 화면 안쪽(ranged_inset)에 들어와야 선다 (12-10 ③).
func test_hold_ready_needs_inside() -> void:
	var r := _rect()
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), r.get_center())).is_true()
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), Vector2(r.get_center().x, r.position.y + 10.0))).is_false()
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), _above())).is_false()
	OffscreenCatchup.get_default().enabled = false
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), _above())).is_true()


## 가까이 낼 때 그림 높이만큼 더 (발 기준: 아래 가장자리에서 몸이 보이지 않게, 독립 검토).
func test_sprite_pad() -> void:
	var d := ARCHER.duplicate() as EnemyData
	d.sprite_offset = Vector2(0, -63)
	assert_vector(OffscreenCatchup.sprite_pad(d)).is_equal(Vector2(63, 126))
	assert_vector(OffscreenCatchup.sprite_pad(null)).is_equal(Vector2.ZERO)
