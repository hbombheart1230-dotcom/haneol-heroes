extends GdUnitTestSuite
## 뱃전을 갑판으로 잇기 (GiantDeckFloorData, 명량 구루시마 36): 영웅이 설 수 있는 자리의 발밑에 배 옆면·물결이 없고,
## 뱃전 높음/낮음의 난간은 그대로 다르며, 값이 없는 거인은 전과 같다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/myeongnyang_kurushima.tres")
const MUD := preload("res://data/enemies/cc_frog.tres")
const STAGE := preload("res://data/stages/myeongnyang_1597.tres")


func _deck(b: EnemyData) -> GiantDeck:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp.target = player
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(b, Vector2.ZERO)
	e.set_physics_process(false)
	var g := FixedGiant.of(e)
	if g == null:
		g = FixedGiant.attach(e, sp, b.boss_feel.fixed_giant)
	return e.get_node("GiantDeck") as GiantDeck


## 걸을 수 있는 자리 가운데 그림이 덮는 곳은 모두 난간 밑줄 앞(= 갑판 널)이다. 난간 뒤는 몸 뒤 벽이라 설 수 없다.
func test_walkable_ground_is_planks_not_hull() -> void:
	var d := BOSS.boss_feel.fixed_giant
	var zone: ZoneData = STAGE.zones[STAGE.zones.size() - 1]
	var size := d.deck.get_size() * d.deck_scale
	var seen := 0
	for low: bool in [false, true]:
		var cut := d.deck_floor.low_cut if low else d.deck_floor.high_cut
		var mid := zone.boss_at + d.deck_offset + Vector2.ZERO
		for x in range(-560, 561, 20):
			for y in range(-1180, -560, 20):
				var at := Vector2(x, y)
				if not Geometry2D.is_point_in_polygon(at, zone.walk_area):
					continue
				var uv := (at - mid) / size + Vector2(0.5, 0.5)
				if uv.y < 0.0 or uv.y > 1.0 or uv.x < 0.0 or uv.x > 1.0:
					continue
				seen += 1
				assert_bool(uv.y < lerpf(cut.x, cut.y, uv.x) - 0.002).override_failure_message("난간 위에 섬 %s 낮음 %s" % [at, low]).is_false()
	assert_int(seen).is_greater(500)
	# 널은 배 옆면이 시작되는 줄(높은 그림의 앞 뱃전) 앞에서 끝난다: 늘여 까는 그림에 옆면·물결이 섞이지 않는다
	assert_float(d.deck_floor.plank_rows.y * d.deck.get_height()).is_less(412.0)
	# 앞끝은 그림 안에서 다 스며든다 (잘린 곧은 줄 없음)
	assert_float(d.deck_floor.high_cut.y + maxf(d.deck_floor.fade_at + d.deck_floor.fade_px * 0.4, d.deck_floor.low_fade.x + d.deck_floor.low_fade.y * 0.4) + 0.035 + 0.1).is_less(1.02)


func test_deck_swaps_rail_and_keeps_signal() -> void:
	var n := _deck(BOSS)
	assert_object(n._high.material).is_not_null()
	assert_bool(n._high.visible and not n._low.visible).is_true()
	n.giant.sink_k = 1.0
	n._process(0.0)
	assert_bool(n._low.visible and not n._high.visible).is_true()
	assert_float((n._low.material as ShaderMaterial).get_shader_parameter("show")).is_equal(1.0)
	n.giant.sink_k = 0.4
	n._process(0.0)
	assert_float((n._low.material as ShaderMaterial).get_shader_parameter("show")).is_equal_approx(0.4, 0.001)
	assert_float((n._high.material as ShaderMaterial).get_shader_parameter("show")).is_equal_approx(0.6, 0.001)
	assert_float((n._high.material as ShaderMaterial).get_shader_parameter("drop")).is_greater(0.0)
	assert_vector(n.position).is_equal(BOSS.boss_feel.fixed_giant.deck_offset)  # 영웅이 선 널은 움직이지 않는다
	n.giant.sink_k = 0.0
	n._process(0.0)
	assert_bool(n._high.visible and not n._low.visible).is_true()


func test_other_giants_are_untouched() -> void:
	assert_object(MUD.boss_feel.fixed_giant.deck_floor).is_null()
	assert_object(_deck(MUD)).is_null()  # 오이당은 뱃전 그림을 안 쓴다
	var plain := BOSS.duplicate() as EnemyData  # 값이 없는 거인: 전처럼 그림째 내려앉으며 겹쳐 바뀐다
	plain.boss_feel = BOSS.boss_feel.duplicate()
	plain.boss_feel.fixed_giant = BOSS.boss_feel.fixed_giant.duplicate()
	plain.boss_feel.fixed_giant.deck_floor = null
	var n := _deck(plain)
	assert_object(n._low.material).is_null()
	n.giant.sink_k = 0.5
	n._process(0.0)
	assert_float(n._low.modulate.a).is_equal_approx(0.5, 0.001)
	assert_float(n._high.modulate.a).is_equal_approx(0.5, 0.001)
	assert_float(n.position.y).is_equal_approx(16.0 + 57.0 * 0.5, 0.01)


func test_shader_is_warmed() -> void:
	assert_bool(FxWarmup.collect([BOSS])["flow"].has(GiantDeckFloorData.SHADER)).is_true()


## 대장이 쓰러지면 (37): 몸이 사라지기 전에는 그대로, 그 뒤 난간이 가라앉고 널이 걷혀 몸 노드가 지워지기 전에 다 물러난다.
func test_deck_leaves_after_the_fall() -> void:
	var n := _deck(BOSS)
	var d := n.giant.data.deck_floor
	var bd := BossFallData.get_default()
	assert_float(bd.hush + bd.fall + bd.rest + d.leave_time).is_less(bd.end())  # 한 번에 끊겨 사라지지 않는다
	var f: BossFall = auto_free(BossFall.new())
	f.set_process(false)
	var m := n._high.material as ShaderMaterial
	f._start_ms = GameTime.now_ms() - 1000  # 쓰러지는 중
	n._leave(f)
	assert_float(f.after_rest(d.leave_time)).is_equal(0.0)
	assert_object(m.get_shader_parameter("leave")).is_null()
	f._start_ms = GameTime.now_ms() - int(bd.end() * 1000.0)
	n._leave(f)
	assert_float(m.get_shader_parameter("leave")).is_equal(1.0)
	assert_float(m.get_shader_parameter("drop")).is_greater_equal(maxf(d.high_art.x, d.high_art.y))  # 난간이 갑판 뒤로 다 들어갔다
	for low: bool in [false, true]:  # 낮아진 채 쓰러져도 남는 널이 없다: 앞 끝(-0.25)이 기운 난간의 가장 높은 밑줄보다 뒤
		var cut := d.low_cut if low else d.high_cut
		var fade := d.low_fade.y if low else d.fade_px
		assert_float(-0.25 + fade * 0.4).is_less(minf(cut.x, cut.y) - maxf(d.high_cut.x, d.high_cut.y))
