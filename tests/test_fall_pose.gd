extends GdUnitTestSuite
## 넘어짐 동작이 없는 졸병의 넘어짐 (FallPose 38): 통째로 돌지 않고 죽는 동작의 칸으로 무너졌다 거꾸로 일어난다. 시간은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/waegun_heavy.tres")
const DT := 1.0 / 60.0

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
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()


func _spawn(d: EnemyData) -> Enemy:
	var e := sp.spawn_at(d, Vector2(0, -200))
	e.set_physics_process(false)
	EnemySprite.update(e, false)
	return e


func _step(e: Enemy) -> void:
	now += DT
	e.reaction.tick(DT)
	EnemySprite.update(e, false)


## 떠 있는 동안 닿는 칸 앞, 닿는 순간 닿는 칸, 다 누웠다가, 선 칸까지 거꾸로. 건너뛰는 칸이 없다.
func test_cells_go_down_and_back_one_by_one() -> void:
	var d := FallPoseData.new()
	var seen: Array[int] = []
	for i in 201:
		var c := FallPose.at(i / 200.0, 0.3, 3, 4, d)
		if seen.is_empty() or seen.back() != c:
			seen.append(c)
	assert_array(seen).is_equal([0, 1, 2, 3, 4, 3, 2, 1, 0])
	assert_int(FallPose.at(0.299, 0.3, 3, 4, d)).is_equal(2)
	assert_int(FallPose.at(0.3, 0.3, 3, 4, d)).is_equal(3)


## 표의 적은 죽는 동작에 그 칸이 있고 제 넘어짐 동작은 없다.
func test_table_matches_the_sheets() -> void:
	var t := FallPoseData.get_default().cells
	assert_bool(t.is_empty()).is_false()
	for id: StringName in t:
		var sheet := (load("res://data/enemies/%s.tres" % id) as EnemyData).sprite_sheet
		var c: PackedInt32Array = t[id]
		assert_int(c.size()).is_equal(3)
		assert_bool(sheet.has_anim("down")).override_failure_message(id).is_false()
		assert_bool(c[0] >= 1 and c[0] <= c[1] and c[1] < sheet.frame_count("death") and c[2] <= c[1]).override_failure_message(id).is_true()


## 아군 포격에 넘어지는 무사: 도는 각 0, 죽는 동작의 칸, 정해진 시간에 일어나고, 닿을 때 한 번 눌린다.
func test_heavy_falls_without_turning_the_whole_picture() -> void:
	var e := _spawn(HEAVY)
	assert_bool(EnemyHits.knock_down(e, true)).is_true()
	var total := Feedback.feel_data().impact_data().down_time
	var flat := e.sprite.scale.y
	var pressed := 0
	var lay := false
	var t := 0.0
	while e.reaction.is_down():
		_step(e)
		t += DT
		if not e.reaction.is_down():
			break
		assert_float(e.sprite.rotation).is_equal_approx(0.0, 0.001)
		assert_str(String(e.sprite.animation)).starts_with("death_")
		assert_str(String(e.sprite.animation)).is_equal("death_%d" % posmod(e.sprite_dir + 4, 8))  # 앞뒤가 반대로 구워진 그림
		lay = lay or e.sprite.frame == 4
		if e.sprite.scale.y < flat * 0.9:
			pressed += 1
			assert_float(t).is_greater_equal(Feedback.feel_data().impact_data().down_lift_time - 0.001)
	assert_bool(lay).is_true()
	assert_int(pressed).is_between(2, 9)
	assert_float(t).is_equal_approx(total, 0.03)
	assert_str(String(e.sprite.animation)).starts_with("idle_")


## 누운 동안 영웅이 둘레를 돌아도 몸은 돌지 않고, 일어나며 돌아본다.
func test_a_lying_body_does_not_spin() -> void:
	var e := _spawn(HEAVY)
	var was := e.sprite_dir
	EnemyHits.knock_down(e, true)
	player.global_position = Vector2(0, -400)  # 뒤로 돌아감
	while e.reaction.down_progress() < FallPoseData.get_default().rise_at - 0.02:
		_step(e)
		assert_int(e.sprite_dir).is_equal(was)
	for i in 90:
		_step(e)
	assert_int(e.sprite_dir).is_not_equal(was)


## 주저앉음은 앉는 칸까지만.
func test_sitting_stops_at_the_sitting_cell() -> void:
	var e := _spawn(HEAVY)
	assert_bool(e.reaction.sit_down(1.4, 0.45)).is_true()
	var deep := 0
	while e.reaction.is_down():
		_step(e)
		if e.reaction.is_down():
			deep = maxi(deep, e.sprite.frame)
			assert_float(e.sprite.rotation).is_equal_approx(0.0, 0.001)
	assert_int(deep).is_equal(3)


## 머리 위 표지·체력 띠·누른 자리를 재는 키는 넘어져도 그대로.
func test_head_height_stays() -> void:
	var e := _spawn(HEAVY)
	var g := GuardIconData.get_default()
	var tall := GuardIcon.head_top(e, g)
	EnemyHits.knock_down(e, true)
	while e.reaction.is_down():
		_step(e)
		if e.reaction.down_progress() > e.reaction.lift_share():  # 떠 있는 동안은 뜬 만큼 높다, 닿은 뒤로는 눌림까지 같음
			assert_float(GuardIcon.head_top(e, g)).is_equal_approx(tall, 1.5)


## 누운 몸을 쳐도 벌떡 서지 않는다 (개별 멈춤 동안은 자세만 다시 놓으므로 맞는 동작이 걸리면 그대로 보였다).
func test_hit_while_lying_keeps_lying() -> void:
	var e := _spawn(HEAVY)
	EnemyHits.knock_down(e, true)
	while e.reaction.down_progress() < 0.5:
		_step(e)
	EnemySprite.start_hit(e)
	EnemySprite.pose(e, 0.0)
	assert_str(String(e.sprite.animation)).starts_with("death_")
	assert_int(e.sprite.frame).is_equal(4)


## 표에 없는 적은 예전 그대로 눕는다.
func test_others_keep_the_old_fall() -> void:
	var d := HEAVY.duplicate() as EnemyData
	d.id = &"someone_else"
	var e := _spawn(d)
	EnemyHits.knock_down(e, true)
	for i in 30:
		_step(e)
	assert_float(absf(e.sprite.rotation)).is_greater(1.0)
	assert_str(String(e.sprite.animation)).starts_with("hit_")
