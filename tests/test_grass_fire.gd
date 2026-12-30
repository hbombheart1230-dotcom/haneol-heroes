extends GdUnitTestSuite
## 만주 들불 (FireGrid·GrassFire): 번지기·타 버리기·다시 자라기, 번개·유성이 붙이고 물결이 끈다, 불 위 피해 (적 크게·영웅 작게).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const GW := preload("res://data/heroes/gwanggaeto.tres")
const SJ := preload("res://data/heroes/sejong.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const FIRE := preload("res://data/stages/hazards/manchuria_fire.tres")
const DT := 1.0 / 60.0


func after_test() -> void:
	for n in get_children():
		if n is StageHazards or n is Projectile:
			n.free()


func _line_fire() -> FireData:
	var d: FireData = FIRE.duplicate()
	d.patches = PackedVector3Array([Vector3(440, 40, 10), Vector3(520, 40, 10), Vector3(600, 40, 10)])  # 칸 가운데에 작은 원: 가로 한 줄 세 칸
	return d


func _steps(g: FireGrid, seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.step(DT)


func test_grid_spreads_one_cell_per_delay_then_burns_out_and_regrows() -> void:
	var g := FireGrid.new(_line_fire())
	assert_int(g.size()).is_equal(3)
	assert_int(g.ignite(Vector2(440, 40), 10.0)).is_equal(1)
	assert_int(g.count(FireGrid.State.BURNING)).is_equal(1)
	_steps(g, g.data.spread_delay - g.data.smoke_time + 0.05)
	assert_bool(g.smoking(1)).is_true()  # 번지기 1초 전부터 이웃 칸에 연기
	_steps(g, g.data.smoke_time)
	assert_int(g.count(FireGrid.State.BURNING)).is_equal(2)
	_steps(g, g.data.spread_delay)
	assert_int(g.count(FireGrid.State.BURNING)).is_equal(3)
	_steps(g, g.data.burn_time)
	assert_int(g.count(FireGrid.State.BURNING)).is_equal(0)
	assert_int(g.count(FireGrid.State.ASH)).is_equal(3)
	assert_int(g.ignite(Vector2(440, 40), 10.0)).is_equal(0)  # 재는 다시 안 붙는다
	_steps(g, g.data.regrow_time)
	assert_int(g.count(FireGrid.State.DRY)).is_equal(3)


func test_douse_puts_out_fire_and_wets_dry_grass() -> void:
	var g := FireGrid.new(_line_fire())
	g.ignite(Vector2(440, 40), 10.0)
	assert_int(g.douse(Vector2(480, 40), 50.0)).is_equal(1)
	assert_int(g.count(FireGrid.State.BURNING)).is_equal(0)
	assert_int(g.ignite(Vector2(520, 40), 10.0)).is_equal(0)  # 젖은 자리는 안 붙는다
	assert_int(g.ignite(Vector2(600, 40), 10.0)).is_equal(1)
	assert_array([g.unburnt(0), g.unburnt(1)]).is_equal([false, true])


func test_pick_ember_prefers_dry_cells_near_enemies_on_screen() -> void:
	var g := FireGrid.new(_line_fire())
	var view := Rect2(0, -600, 720, 1280)
	assert_int(g.pick_ember(view, Vector2(440, 40), PackedVector2Array([Vector2(600, 60)]), 60.0)).is_equal(2)
	assert_int(g.pick_ember(view, Vector2(440, 40), PackedVector2Array(), 60.0)).is_equal(0)  # 적이 없으면 영웅 가까이
	assert_int(g.pick_ember(Rect2(3000, 3000, 10, 10), Vector2.ZERO, PackedVector2Array(), 60.0)).is_equal(-1)


func test_manchuria_fire_data_and_skill_elements() -> void:
	assert_bool(FIRE.ignite.has(&"thunder")).is_true()
	assert_bool(FIRE.ignite.has(&"meteor")).is_true()
	assert_bool(FIRE.douse.has(&"water")).is_true()
	assert_int(FIRE.enemy_damage).is_greater(FIRE.hero_damage * 3)  # 중립이지만 적에게 훨씬 세게
	for p in FIRE.patches:
		assert_float(Vector2(p.x, p.y).length() - p.z).is_greater(150.0)  # 시작 자리 가까이엔 풀밭이 없다
	assert_str(String(GW.kit.charge.element)).is_equal("thunder")  # 낙뢰
	assert_str(String(GW.kit.dash.element)).is_equal("thunder")  # 벽력돌파
	assert_str(String(SJ.kit.dash.element)).is_equal("meteor")  # 유성
	assert_str(String(YI.kit.charge.element)).is_equal("water")  # 해일검기
	assert_str(String(GW.kit.tap.element)).is_equal("")


func _setup(d: FireData) -> GrassFire:
	var hz := StageHazards.new()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	p.global_position = Vector2(-2000, -2000)
	hz.player = p
	add_child(hz)
	hz.setup([d] as Array[StageHazardData])
	var f := hz.get_child(0) as GrassFire
	f.set_physics_process(false)
	return f


func test_elements_ignite_and_douse_through_events() -> void:
	var f := _setup(_line_fire())
	ElementEvents.emit(&"thunder", Vector2(440, 40), 0.0)
	assert_int(f.grid.count(FireGrid.State.BURNING)).is_greater(0)
	ElementEvents.emit(&"water", Vector2(440, 40), 0.0)
	assert_int(f.grid.count(FireGrid.State.BURNING)).is_equal(0)
	ElementEvents.emit(&"glyph", Vector2(600, 40), 0.0)  # 다른 성질은 반응 없음
	assert_int(f.grid.count(FireGrid.State.BURNING)).is_equal(0)


func test_water_projectile_douses_along_its_path() -> void:
	var f := _setup(_line_fire())
	f.grid.ignite(Vector2(600, 40), 10.0)
	var pr: Projectile = PROJECTILE_SCENE.instantiate()
	pr.set_meta(&"element", &"water")
	add_child(pr)
	pr.set_physics_process(false)
	pr.global_position = Vector2(600, 40)
	f._physics_process(DT)
	assert_int(f.grid.count(FireGrid.State.BURNING)).is_equal(0)
	assert_int(f.doused).is_greater(0)


func test_fire_burns_enemies_hard_and_the_hero_lightly() -> void:
	var f := _setup(_line_fire())
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = Vector2(440, 40)
	e.health.max = 999
	e.health.current = 999
	f.host.player.global_position = Vector2(520, 40)
	f.grid.ignite(Vector2(520, 40), 60.0)
	f._burn_units()
	assert_int(e.health.current).is_equal(999 - FIRE.enemy_damage)
	assert_int(f.host.player.health.current).is_equal(100 - FIRE.hero_damage)
	assert_float(f.host.player.hurt_time_left()).is_equal(0.0)  # 화상은 피격 무적을 주지 않는다
	f.host.player.grant_invulnerability(1.0)
	f._burn_units()
	assert_int(f.host.player.health.current).is_equal(100 - FIRE.hero_damage)  # 대시·무적 중엔 안 탄다


func test_ember_warns_then_ignites() -> void:
	var f := _setup(_line_fire())
	f.host.player.global_position = Vector2(520, 40)
	f.clock.wait = 0.01
	f._physics_process(DT)
	assert_int(f.ember).is_not_equal(-1)
	for i in roundi((FIRE.warn_time + 0.1) / DT):
		f._physics_process(DT)
	assert_int(f.embers).is_equal(1)
	assert_int(f.grid.count(FireGrid.State.BURNING)).is_greater(0)


## 타는 칸 수·상태 판 번호 (2026-12-03 한가한 틀: 불이 없으면 그림이 그대로라 상태가 바뀔 때만 다시 그린다).
func test_burning_count_and_version_follow_every_state_change() -> void:
	var g := FireGrid.new(_line_fire())
	var v := g.version
	g.ignite(g.at[0], 1.0)
	assert_int(g.burning).is_equal(g.count(FireGrid.State.BURNING))
	assert_int(g.version).is_greater(v)
	for i in 400:  # 번지고 타 버리고 다시 자라는 동안 늘 맞는다
		v = g.version
		var before := g.state.duplicate()
		g.step(0.05)
		assert_int(g.burning).is_equal(g.count(FireGrid.State.BURNING))
		if g.state != before:
			assert_int(g.version).is_greater(v)
		else:
			assert_int(g.version).is_equal(v)
	g.ignite(g.at[1], 1.0)
	g.douse(g.at[1], 500.0)
	assert_int(g.burning).is_equal(0)


## 사용자 20.16 '전장 효과 얼룩' (12-20): 불이 다 탄 재 자국은 ash_fade초 동안 옅어져 사라진다 — 바닥에 남는 그리기 0.
## 칸은 regrow_time까지 재 그대로 (다시 안 붙음). 바탕은 먹 번짐 그림 (단색 다각형 덩어리 없음).
func test_ash_stain_fades_to_nothing_but_cell_stays_ash() -> void:
	var f := _setup(_line_fire())
	f.grid.ignite(f.grid.at[0], 300.0)
	var h := f.host
	f.host = null  # 그리기 범위 = 전부
	for i in roundi((f.data.burn_time + 0.1) / DT):
		f.grid.step(DT)
	assert_int(f.grid.count(FireGrid.State.ASH)).is_equal(3)
	f._draw()
	assert_int(f.ash_drawn).is_equal(3)
	for i in roundi((f.data.ash_fade + 0.1) / DT):
		f.grid.step(DT)
	f._draw()
	assert_int(f.ash_drawn).is_equal(0)
	assert_int(f.grid.count(FireGrid.State.ASH)).is_equal(3)
	assert_int(f.grid.ignite(f.grid.at[0], 10.0)).is_equal(0)
	f.host = h


func test_ash_alpha_and_every_fire_fades_before_regrow() -> void:
	assert_float(GrassFire.ash_alpha(0.0, 5.0)).is_equal(1.0)
	assert_float(GrassFire.ash_alpha(5.0, 5.0)).is_equal(0.0)
	assert_float(GrassFire.ash_alpha(9.0, 5.0)).is_equal(0.0)
	var dir := DirAccess.open("res://data/stages/hazards")
	var n := 0
	for fn in dir.get_files():
		var r := load("res://data/stages/hazards/" + fn.trim_suffix(".remap"))
		if r is FireData:
			n += 1
			assert_float((r as FireData).ash_fade).is_greater(0.0)
			assert_float((r as FireData).ash_fade).is_less((r as FireData).regrow_time)
	assert_int(n).is_greater(0)


## 30: 그림의 자리 = 데는 칸. 땅은 칸을 셰이더의 OUT(28px) 안에서만 넘고, 불길의 밑동은 칸 안이며, 모두 한 묶음이다 (칸 수와 상관없이 그리기 한 번).
func test_fire_picture_sits_on_the_burning_cells() -> void:
	var f := _setup(_line_fire())
	var h := f.host
	f.host = null
	f.grid.ignite(f.grid.at[0], 10.0)
	_steps(f.grid, f.data.spread_delay + 0.3)
	assert_int(f.grid.burning).is_equal(2)
	assert_float(f.grid.edge(0, Vector2i.RIGHT)).is_equal(0.0)  # 오른쪽 이웃도 탄다: 이어진 안쪽
	assert_float(f.grid.edge(1, Vector2i.RIGHT)).is_equal(1.0)  # 아직 안 탄 풀: 번지는 앞쪽
	f._draw()
	assert_int(f.view.art.shown).is_between(12 + 2, 12 + 2 * FireView.TUFTS)  # 땅 = 타는 두 칸과 둘레 (4×3) + 불길: 모두 한 묶음
	assert_int(f.view.art.points.size()).is_equal(0)
	f.grid.douse(f.grid.at[0], 999.0)
	f._draw()
	assert_int(f.ash_drawn).is_equal(2)  # 타던 두 칸만 재. 탄 적 없이 젖은 셋째 칸은 자국이 없다 (38)
	assert_int(f.view.art.shown).is_equal(12)  # 두 칸과 둘레의 땅만, 불길 없음
	_steps(f.grid, f.data.ash_fade + 0.1)
	f._draw()
	assert_int(f.view.art.shown).is_equal(0)  # 재도 사라지면 남는 그림이 없다
	f.host = h


## 불길은 가장자리가 크고 안쪽은 낮다. 밑동의 높이는 칸 안에서 흩어진다 (가로줄로 안 선다).
func test_flames_are_tall_at_the_edge_and_scattered() -> void:
	var inner := FireView.tuft_size(Vector2(0.3, 0.0), [0.0, 0.0, 0.0, 0.0], 0.9)
	assert_float(inner).is_between(0.2, 0.5)  # 안쪽도 불이 보인다 (밟으면 덴다)
	assert_float(FireView.tuft_size(Vector2(0.3, 0.0), [0.0, 1.0, 0.0, 0.0], 0.9)).is_greater(inner * 1.6)
	assert_float(FireView.tuft_size(Vector2(-0.3, 0.0), [0.0, 1.0, 0.0, 0.0], 0.9)).is_equal(inner)  # 먼 쪽 가장자리는 상관없다
	var rows := {}
	for i in 8:
		for j in FireView.TUFTS:
			var s := FireView.spot(i, j, 80.0)
			assert_float(absf(s.x)).is_less(40.0)
			assert_float(s.y).is_between(-30.0, 38.0)
			rows[roundi(s.y / 6.0)] = true
	assert_int(rows.size()).is_greater(8)


## 타는 땅의 그림은 데는 칸에서 조금만 벗어난다: 넘침 28px, 파임 20px까지 (셰이더 끝값). 칸 계단을 둥글게 메우고 깎는 몫 (37, 전에는 넘침 12), 칸 밖은 그을음뿐. fire_reach는 그을음도 세므로, 데는 자리에 불이 보이는지는 낱장의 불빛 색으로 본다.
func test_the_burning_ground_stays_near_its_cells() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/ground_fire.gdshader")
	for pair: Array in [["OUT", 28.0], ["BITE", 20.0]]:
		var m := RegEx.create_from_string("const float %s = ([0-9.]+);" % pair[0]).search(code)
		assert_object(m).is_not_null()
		assert_float(m.get_string(1).to_float()).is_less_equal(pair[1])


## 이웃 칸이 꺼질 때 불길은 제자리에서 천천히 옮는다 (한 번에 튀지 않는다), 그리고 늘 제 칸 안에 선다 (34).
func test_flames_slide_when_a_neighbour_goes_out() -> void:
	var f := _setup(_line_fire())
	f.set_physics_process(false)
	f.grid.ignite(Vector2(520, 40), 400.0)
	var i := f.grid.cell_at(Vector2(520, 40))
	var was: Array = []
	f.view._grow(i, 0.0, was)
	f.grid.state[f.grid.cell_at(Vector2(600, 40))] = FireGrid.State.ASH
	for step in 30:
		var now: Array = []
		f.view._grow(i, 0.05, now)
		if now.size() == was.size():
			for k in now.size():
				assert_float((now[k][0] as Vector2).distance_to(was[k][0])).is_less(8.0)
		for t: Array in now:
			assert_int(f.grid.cell_at(t[0])).is_equal(i)
		was = now


## 예고가 덮은 칸은 불이 낮아진다.
func test_fire_sinks_under_a_warning() -> void:
	var circle := func(p: Vector2) -> bool: return p.distance_to(Vector2(440, 40)) < 30.0
	assert_bool(FireView.covered([circle] as Array[Callable], Vector2(440, 40))).is_true()
	assert_bool(FireView.covered([circle] as Array[Callable], Vector2(600, 40))).is_false()
	var f := _setup(_line_fire())
	f.host = null
	f.grid.ignite(f.grid.at[0], 10.0)
	f._draw()
	var before := Array(f.view.heat.slice(0, FireView.TUFTS)).max() as float
	f.view.quiet[0] = 1.0
	f.view.hush[0] = 1
	for i in 10:
		f.view._clock += 0.05
		f._draw()
	assert_float(Array(f.view.heat.slice(0, FireView.TUFTS)).max() as float).is_less(before * 0.5)


## 진짜 적의 예고: 바닥 범위를 그리는 공격만 불을 낮춘다. 겨눔 줄뿐인 사격은 영웅 발밑 불을 흐리지 않는다 (검토).
func test_only_drawn_floor_warnings_calm_the_fire() -> void:
	var made: Array[Enemy] = []
	for path: String in ["res://data/enemies/heavy.tres", "res://data/enemies/archer.tres"]:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = load(path)
		add_child(auto_free(e))
		e.set_physics_process(false)
		made.append(e)
	assert_bool(FireView.tells(made[0])).is_false()  # 아직 예고 아님
	for e in made:
		e.attack.state = EnemyAttack.State.WINDUP
	assert_bool(made[1].attack.is_shoot()).is_true()
	assert_bool(FireView.tells(made[0])).is_true()
	assert_bool(FireView.tells(made[1])).is_false()


## 칸 상태 표: 음수 자리의 풀밭에서도 타는 칸의 점이 제자리에 적힌다. 안쪽 칸에도 불이 하나는 선다.
func test_state_table_marks_burning_cells_at_negative_places() -> void:
	var d: FireData = FIRE.duplicate()
	d.patches = PackedVector3Array([Vector3(-450, -700, 200)])
	var f := _setup(d)
	f.host = null
	f.grid.ignite(Vector2(-450, -700), 10.0)
	f._draw()
	var from: Vector2 = (f.view.material as ShaderMaterial).get_shader_parameter("map_from")
	var hit := 0
	for i in f.grid.size():
		var k := Vector2i((f.grid.at[i] / d.cell).floor() - from)
		var on := f.grid.state[i] == FireGrid.State.BURNING
		hit += int(on)
		assert_bool(f.view._img.get_pixelv(k).r > 0.5).is_equal(on)
		var tall := 0.0
		for j in FireView.TUFTS:
			tall = maxf(tall, FireView.tuft_size(Vector2.ZERO, [0.0, 0.0, 0.0, 0.0], FireView.lot(i, j), j == f.view._first[i]))
		assert_float(tall).is_greater(0.15)
	assert_int(hit).is_greater(0)


## 번지기 전 연기의 정도: 1초 동안 0 → 1, 붙으면 -1. 자료는 읽기만 한다.
func test_smoke_part_climbs_until_the_cell_catches() -> void:
	var g := FireGrid.new(_line_fire())
	g.ignite(g.at[0], 10.0)
	_steps(g, g.data.spread_delay - g.data.smoke_time + 0.1)
	var early := g.smoke_part(1)
	assert_float(early).is_between(0.0, 0.25)
	_steps(g, g.data.smoke_time - 0.2)
	assert_float(g.smoke_part(1)).is_between(0.8, 1.0)
	_steps(g, 0.2)
	assert_float(g.smoke_part(1)).is_equal(-1.0)
	assert_int(g.state[1]).is_equal(FireGrid.State.BURNING)


## 영웅 앞 불길은 발목까지이고 타는 칸 밖으로 나가지 않는다.
func test_front_flames_stay_low_and_inside() -> void:
	var f := _setup(_line_fire())
	f.grid.ignite(f.grid.at[1], 10.0)  # 가운데 칸만 (480~560)
	assert_float(FireView.FRONT_TALL).is_less(35.0)
	for x: float in [482.0, 520.0, 558.0]:
		var r := f.view.front_row(Vector2(x, 78.0))
		assert_float((r[0] as Vector2).x - float(r[1]) * 0.5).is_greater_equal(479.9)
		assert_float((r[0] as Vector2).x + float(r[1]) * 0.5).is_less_equal(560.1)
		assert_float((r[0] as Vector2).y).is_less_equal(80.0)


func test_fire_is_warmed_and_ring_flames_stand_on_the_hit_circle() -> void:
	assert_array(FxWarmup.collect([FIRE])["flow"]).contains([FireArt.SHADER])
	for r: float in [20.0, 80.0, 150.0]:
		var all := PilsalFireRing.tongues(r, 1.0, 0.0, 150.0)
		assert_int(all.size()).is_equal(20)  # 커지는 동안 수가 같다 (자리가 안 튄다)
		for t: Array in all:
			assert_float(absf((t[0] as Vector2).x) + float(t[1]) * 0.5).is_less_equal(maxf(r * 1.05, float(t[1]) * 0.5 + 0.01))
			if (t[0] as Vector2).y > r * 0.7:
				assert_float(float(t[3])).is_less(40.0)  # 앞쪽은 발목까지


## 불씨 예고 고리는 정말로 그려진다 (31: draw 밖에서 불러 엔진이 막던 것). 예고가 끝나면 더 안 그린다.
func test_ember_ring_is_really_drawn() -> void:
	var f := _setup(_line_fire())
	f.ember = 0
	f.clock.warn = 1.0
	f.queue_redraw()
	for i in 4:
		await get_tree().process_frame
	assert_int(f.view.rings).is_greater(0)
	f.ember = -1
	f.queue_redraw()
	for i in 4:
		await get_tree().process_frame
	var n := f.view.rings
	f.queue_redraw()
	for i in 4:
		await get_tree().process_frame
	assert_int(f.view.rings).is_equal(n)
