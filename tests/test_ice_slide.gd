extends GdUnitTestSuite
## 요동 구역 1 얼음 (IceFloorData, 2026-12-02 사용자 '나'): 적만 미끄러진다 — 돌아서지 못해 지나치고, 맞으면 멀리.
## 영웅 조작은 그대로. 얼음 없는 구역·전장은 지금 게임 그대로.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const YODONG := "res://data/stages/yodong_402.tres"
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	await get_tree().physics_frame  # 물리 프레임 안에서 굴린다: 밖이면 move_and_slide가 앞 스위트가 남긴 그리기 틀 길이(아주 짧음)를 써 안 움직였다 (28)
	BossSim.reset_globals()  # 앞 스위트가 남긴 멈춤·예고·필살 상태면 적이 안 달려 지나침이 3px로 재지던 것 (12-23)
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):  # 앞 스위트가 남긴 적이 서로 밀어내기(EnemySteer.peers)로 미끄럼을 바꾸던 것 (12-23)
		n.remove_from_group(Enemy.GROUP)
		n.queue_free()
	AttackTokens.clear()  # 앞 스위트(test_stage_data의 main)가 쥔 채 지워진 공격권이 남으면, 이 적은 공격권 없이 둘레 고리로 느려져 미끄럼이 짧게 재진다 (18.1 순서 의존)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	add_child(sp)
	sp.set_process(false)
	sp.set_physics_process(false)


func _foe(at: Vector2) -> Enemy:
	var e := sp.spawn_at(SOLDIER, at)
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	e.attack = null  # 걸음만 잰다 (공격 예고·휘두르기 없이)
	return e


func _run(e: Enemy, secs: float) -> void:
	for i in int(secs / DT):
		e._physics_process(DT)


func test_only_yodong_zone_one_is_ice() -> void:
	var st := load(YODONG) as StageTheme
	assert_object(st.zones[0].ice).is_not_null()
	for i in range(1, st.zones.size()):
		assert_object(st.zones[i].ice).is_null()
	for f in DirAccess.get_files_at("res://data/stages"):
		if f.ends_with(".tres") and f != "yodong_402.tres":
			var other := load("res://data/stages/" + f) as StageTheme
			if other == null:
				continue  # 전장이 아닌 자료 (noryang_clarity.tres 같은 보정 값)
			for z: ZoneData in other.zones:
				assert_object(z.ice).override_failure_message(f).is_null()


func test_chase_eases_toward_want() -> void:
	var ice := IceFloorData.new()
	var want := Vector2(120, 0)
	assert_that(IceSlide.chase(null, Vector2.ZERO, want, 120, DT, false)).is_equal(want)  # 얼음 없음 = 그대로
	assert_that(IceSlide.chase(ice, Vector2.ZERO, want, 120, DT, true)).is_equal(want)  # 공격 중엔 그대로 (예고 자리)
	var v := Vector2.ZERO
	for i in int(ice.turn_time * 0.5 / DT):
		v = IceSlide.chase(ice, v, want, 120, DT, false)
	assert_float(v.x).is_between(40.0, 80.0)  # 반쯤
	for i in int(ice.turn_time / DT) + 2:
		v = IceSlide.chase(ice, v, want, 120, DT, false)
	assert_that(v).is_equal(want)


## 영웅이 적 뒤로 넘어가면: 얼음 위 적은 한동안 원래 쪽으로 더 미끄러져 간다 (지나침), 맨땅 적은 곧장 돌아선다.
func test_enemy_overshoots_on_ice() -> void:
	var over := []
	var why := []  # 덜 달리는 까닭을 잡으려는 값 (12-23 순서에 따라 3~16px)
	for on in [false, true]:
		sp.ice = IceFloorData.new() if on else null
		var e := _foe(Vector2(0, 90000))  # 멀리: 앞 스위트가 남긴 벽·몸에 걸려 덜 미끄러지던 것으로 보임
		player.global_position = Vector2(600, 90000)
		_run(e, 1.0)  # 오른쪽으로 달림
		player.global_position = Vector2(-600, 90000)  # 등 뒤로
		var x0 := e.global_position.x
		why.append("달림 %.0f 속도 %.0f×%.2f 돌기 %.2f" % [x0, e.move_speed, e.speed_scale(), e._detour_left])
		var far := x0
		for i in int(0.6 / DT):
			e._physics_process(DT)
			far = maxf(far, e.global_position.x)
		over.append(far - x0)
		e.free()
	assert_float(over[0]).is_less(6.0)
	assert_float(over[1]).override_failure_message("지나침 맨땅 %.1f · 얼음 %.1f (다른 적 %d) %s" % [over[0], over[1], get_tree().get_node_count_in_group(Enemy.GROUP), why]).is_greater(over[0] + 20.0)


## 맞아서 밀리면 얼음 위에서 더 멀리.
func test_knockback_slides_farther_on_ice() -> void:
	var dist := []
	for on in [false, true]:
		sp.ice = IceFloorData.new() if on else null
		player.global_position = Vector2(0, 2000)  # 멀리 (쫓는 걸음이 옆으로 거의 안 섞이게)
		var e := _foe(Vector2.ZERO)
		e.apply_knockback(Vector2(600, 0))
		_run(e, 1.2)
		dist.append(e.global_position.x)
		e.free()
	assert_float(dist[1]).is_greater(dist[0] * 1.4)


## 우두머리는 기본으로 안 미끄러진다.
func test_bosses_hold_their_ground() -> void:
	var ice := IceFloorData.new()
	var boss := EnemyData.new()
	boss.is_boss = true
	var e := Enemy.new()
	e.data = boss
	assert_bool(ice.slides(e)).is_false()
	ice.bosses = true
	assert_bool(ice.slides(e)).is_true()
	e.data = SOLDIER
	ice.bosses = false
	assert_bool(ice.slides(e)).is_true()
	e.free()


## 구역을 넘거나 전장을 바꾸면 스포너 얼음이 그 구역 것으로 (얼음 없는 전장엔 남지 않음).
func test_zone_hop_sets_and_clears_the_ice() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd")
	assert_bool(src.contains("main.spawner.ice = z.ice")).is_true()
	assert_bool(src.contains("main.spawner.ice = null")).is_true()
