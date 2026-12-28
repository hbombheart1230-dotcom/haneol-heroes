extends GdUnitTestSuite
## 만주 고구려 기병 돌격 (33): 자료가 앞뒤 맞음(말 수·시트 줄·판정 획), 말마다 다른 걸음·크기·빠르기, 쐐기 모양(앞 셋 좁고 뒤로 넓게), 그림 조각 묶음(SetPieceBatch).

const EVENT := preload("res://data/stages/setpieces/manchuria_samjogo.tres")


func _scene() -> CavalrySceneData:
	return EVENT.show.scene as CavalrySceneData


func test_data_is_consistent() -> void:
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	var d := _scene()
	var n := 0
	for r in d.rows:
		n += r
	assert_int(n).override_failure_message("쐐기 말 수 = 시트 낱 수").is_equal(d.crowd.count)
	assert_int(d.crowd.cells.x).is_equal(d.crowd.frames)
	for r in d.horse_rows:
		assert_int(r).is_between(0, d.crowd.cells.y - 1)
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_float(EVENT.commander_scale).is_equal(0.5)  # 우두머리 0, 적장 절반은 그대로
	assert_array(d.warm_textures()).is_not_empty()
	for k: String in ["dust_per_horse", "dust_life", "dust_size", "dust_tint", "trail_puffs", "trail_life", "trail_size", "hoof_color", "hoof_size", "trail_tint", "lance_len", "lance_color", "shake", "dodge_from", "horse_rows"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()  # (그림 코드가 읽는 이름이 자료에 있어야: 없으면 장면이 열릴 때 오류)
	assert_float(d.dust_life).is_between(0.2, 0.8)
	assert_float(d.trail_life).is_less_equal(0.6)


func test_each_horse_runs_its_own_way() -> void:
	var c := SetPieceCrowd.new(_scene().crowd, _scene().seed_value)
	var cells := {}
	for i in c.d.count:
		cells[c.cell(i, 0.37)] = true
	assert_int(cells.size()).override_failure_message("같은 순간 말마다 다리 칸이 달라야").is_greater_equal(8)
	var scales := {}
	for i in c.d.count:
		scales[snappedf(c.scale[i], 0.001)] = true
		assert_float(c.scale[i]).is_between(0.9, 1.1)
	assert_int(scales.size()).is_greater_equal(10)


func test_wedge_is_tight_at_the_head_and_wide_behind() -> void:
	var d := _scene()
	var widths: Array[float] = []
	for r in d.rows.size():
		widths.append((d.rows[r] - 1) * (d.lane_gap + r * d.lane_grow))
	assert_float(widths[0]).is_equal(0.0)
	for r in range(1, widths.size()):
		assert_float(widths[r]).override_failure_message("줄 %d: 뒤로 갈수록 넓게" % r).is_greater_equal(widths[r - 1])
	assert_int(d.rows[0] + d.rows[1]).is_equal(3)  # 앞 셋


func test_batch_collects_quads_and_strips_into_one_draw() -> void:
	var b := SetPieceBatch.new()
	b.open()
	b.quad(Vector2(10, 10), Vector2(8, 8), 0.5, Color.WHITE)
	b.strip(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 2)]), PackedFloat32Array([2, 2, 1]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
	assert_int(b._idx.size()).is_equal(6 + 12)
	assert_int(b._pts.size()).is_equal(4 + 6)


const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/gwanggaeto.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _event() -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([EVENT] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _enemy(at: Vector2, elite: bool = false) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	var d := SOLDIER.duplicate() as EnemyData
	d.is_elite = elite
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 5000
	e.health.current = 5000
	return e


## 쓸기에 맞은 졸병은 말이 달리는 오른쪽으로 날고, 쓸기가 끝난 뒤 어떤 적에게도 BLOW 표시가 남지 않으며 (표시가 남으면 다음 영웅 타도 엉뚱한 쪽으로 넘어진다),
## 살아남은 정예는 표시 없이 영웅 타 기준(HitBlow.mine)을 그대로 따른다.
func test_sweep_flings_soldier_right_and_leaves_no_blow_mark_behind() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var soldier := _enemy(view.position + view.size * Vector2(0.5, 0.5))
	var elite := _enemy(view.position + view.size * Vector2(0.3, 0.4), true)
	HitBlow.clear()
	ev.begin_warn()
	ev.strike()
	assert_bool(soldier.health.is_alive()).is_false()
	assert_bool(elite.health.is_alive()).is_true()
	assert_vector(soldier.last_hit_dir()).is_equal_approx(Vector2.RIGHT, Vector2(0.01, 0.01))  # 오른쪽으로
	assert_bool(soldier.has_meta(EnemyDamage.BLOW)).is_false()
	assert_bool(elite.has_meta(EnemyDamage.BLOW)).is_false()
	assert_bool(HitBlow.mine(elite)).is_true()
	assert_bool(HitBlow.mine(soldier)).is_true()


## 말 줄은 화면 안에 산 졸병만 보고 정한다 (정예와 화면 밖은 아님).
func test_the_wedge_looks_only_at_grunts_on_screen() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var soldier := _enemy(view.position + view.size * Vector2(0.5, 0.7))
	_enemy(view.position + view.size * Vector2(0.3, 0.4), true)
	_enemy(view.position + view.size * Vector2(0.5, 1.4))
	ev.begin_warn()
	var painter = ev.show_node._ships
	assert_array(Array(painter._grunts(view))).is_equal([soldier.global_position.y])
