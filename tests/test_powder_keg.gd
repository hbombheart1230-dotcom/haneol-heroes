extends GdUnitTestSuite
## 화약통 (PowderKegData·KegPlan·PowderKegs): 치면 심지 → 터져 둘레의 적·영웅 모두, 이어 터짐, 다시 놓임, 기술 판정 알림으로 붙음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const KEG := preload("res://data/stages/hazards/tsushima_keg.tres")


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _host() -> StageHazards:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	p.global_position = Vector2(5000, 5000)
	hz.player = p
	return hz


func _enemy(pos: Vector2, hp: int = 999) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = hp
	e.health.current = hp
	return e


## 통 두 개를 정해진 자리에 (놓기 건너뜀).
func _kegs(hz: StageHazards, at: Array) -> PowderKegs:
	hz.setup([KEG] as Array[StageHazardData])
	var k := hz.get_child(0) as PowderKegs
	k._placed = true
	for p in at:
		k.plan.add(p)
	return k


func _run(k: PowderKegs, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		k._physics_process(1.0 / 60.0)
		t += 1.0 / 60.0


func test_plan_light_tick_blast_and_respawn() -> void:
	var p := KegPlan.new()
	p.add(Vector2.ZERO)
	p.add(Vector2(1000, 0))
	assert_int(p.light_in(Vector2(50, 0), 20.0, 38.0, 0.4)).is_equal(1)
	assert_bool(p.lit(0)).is_true()
	assert_bool(p.lit(1)).is_false()
	assert_array(Array(p.tick(0.3, 5.0))).is_empty()
	assert_array(Array(p.tick(0.2, 5.0))).is_equal([0])
	assert_bool(p.alive(0)).is_false()
	assert_array(Array(p.tick_respawn(4.0))).is_empty()
	assert_array(Array(p.tick_respawn(1.1))).is_equal([0])
	assert_bool(p.alive(0)).is_true()


func test_arc_and_segment_light_only_what_they_touch() -> void:
	var p := KegPlan.new()
	p.add(Vector2(100, 0))
	p.add(Vector2(-100, 0))
	assert_int(p.light_arc(Vector2.ZERO, Vector2.RIGHT, 80.0, 0.6, 30.0, 0.4)).is_equal(1)
	assert_bool(p.lit(0)).is_true()
	assert_bool(p.lit(1)).is_false()
	assert_int(p.light_seg(Vector2(-300, 40), Vector2(0, 40), 20.0, 30.0, 0.4)).is_equal(1)
	assert_bool(p.lit(1)).is_true()


func test_blast_hits_enemies_and_hero_alike_and_chains() -> void:
	var hz := _host()
	var k := _kegs(hz, [Vector2.ZERO, Vector2(KEG.blast_radius * 0.8, 0), Vector2(3000, 0)])
	var near := _enemy(Vector2(60, 40))
	var far := _enemy(Vector2(-900, 0))
	hz.player.global_position = Vector2(-80, 0)
	k.light(0, 0.0)
	_run(k, 0.05)
	assert_int(k.blasts).is_equal(1)
	assert_int(near.health.current).is_equal(999 - KEG.enemy_damage)
	assert_int(far.health.current).is_equal(999)
	assert_int(hz.player.health.current).is_equal(100 - KEG.hero_damage)  # 양날: 영웅도
	assert_bool(k.plan.lit(1)).is_true()  # 둘레의 통이 이어 붙음
	assert_bool(k.plan.lit(2)).is_false()
	_run(k, KEG.chain_fuse + 0.05)
	assert_int(k.blasts).is_equal(2)
	assert_int(k.chained).is_equal(1)


func test_dashing_hero_is_not_hit() -> void:
	var hz := _host()
	var k := _kegs(hz, [Vector2.ZERO])
	hz.player.global_position = Vector2(30, 0)
	hz.player.grant_invulnerability(1.0)
	k.light(0, 0.0)
	_run(k, 0.05)
	assert_int(k.hero_hits).is_equal(0)
	assert_int(hz.player.health.current).is_equal(100)


func test_skill_impact_and_hit_light_a_keg_but_target_lookups_do_not() -> void:
	var hz := _host()
	var k := _kegs(hz, [Vector2(200, 0), Vector2(-600, 0)])
	var ctx := SkillContext.new()
	ctx.enemy_source = func() -> Array: return []
	ctx.enemies_in_radius(Vector2(150, 0), 300.0)  # 찾기 조회만으로는 안 터진다
	assert_bool(k.plan.lit(0)).is_false()
	ctx.impact(Vector2(150, 0), Vector2.ZERO, 30.0)  # 기술이 내리꽂힌 자리
	assert_bool(k.plan.lit(0)).is_true()
	var en := _enemy(Vector2(-560, 0))
	ctx.hit(en, 5, false)  # 통 바로 옆 적을 쳤다
	assert_bool(k.plan.lit(1)).is_true()


func test_placement_keeps_kegs_apart_and_off_the_hero() -> void:
	var hz := _host()
	hz.player.global_position = Vector2.ZERO
	hz.player.walk_area = PackedVector2Array([Vector2(-1200, -1200), Vector2(1200, -1200), Vector2(1200, 1200), Vector2(-1200, 1200)])
	hz.setup([KEG] as Array[StageHazardData])
	var k := hz.get_child(0) as PowderKegs
	k._place_all()
	assert_int(k.plan.at.size()).is_equal(KEG.count)
	for i in k.plan.at.size():
		assert_float(k.plan.at[i].length()).is_greater_equal(KEG.clear_radius)
		for j in range(i + 1, k.plan.at.size()):
			assert_float(k.plan.at[i].distance_to(k.plan.at[j])).is_greater_equal(KEG.min_gap)


func test_dashing_through_a_keg_lights_it() -> void:
	var hz := _host()
	var k := _kegs(hz, [Vector2(0, 0), Vector2(900, 0)])
	hz.player.global_position = Vector2(20, 0)
	k._physics_process(1.0 / 60.0)
	assert_bool(k.plan.lit(0)).is_false()  # 걸어서 닿기만 하면 안 붙음
	hz.player._dash_time_left = 0.2  # 내닫는 중
	k._physics_process(1.0 / 60.0)
	assert_bool(k.plan.lit(0)).is_true()
	assert_bool(k.plan.lit(1)).is_false()


## 입체감 (12-29): 통·밝은 쇠테·그림자는 한 시트 (그리기 호출이 묶인다), 쇠테 칸은 통과 같은 크기라 휜 쇠테 자리에 그대로 겹친다.
func test_picture_cells_share_one_sheet_and_line_up() -> void:
	var keg := KEG.texture as AtlasTexture
	var hoops := KEG.hoops_lit as AtlasTexture
	var shadow := KEG.shadow as AtlasTexture
	var whole := Rect2(Vector2.ZERO, keg.atlas.get_size())
	for t: AtlasTexture in [keg, hoops, shadow]:
		assert_object(t.atlas).is_same(keg.atlas)
		assert_bool(whole.encloses(t.region)).is_true()
	assert_vector(hoops.region.size).is_equal(keg.region.size)
	var grown := PropShadow.rect_of(Rect2(Vector2.ZERO, keg.region.size)).size
	assert_float(shadow.region.size.aspect()).is_equal_approx(grown.aspect(), 0.03)


## 밝은 쇠테는 통 밖으로 나가지 않고, 가운데가 양끝보다 아래로 휘어 있다 (곧은 띠가 되면 다시 납작해진다).
func test_lit_hoops_stay_on_the_keg_and_bow_down() -> void:
	var sheet := (KEG.texture as AtlasTexture).atlas.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	var keg := Rect2i((KEG.texture as AtlasTexture).region)
	var hoops := Rect2i((KEG.hoops_lit as AtlasTexture).region)
	var stray := 0
	var first := {}
	for x in keg.size.x:
		for y in keg.size.y:
			if sheet.get_pixel(hoops.position.x + x, hoops.position.y + y).a < 0.5:
				continue
			if not first.has(x):
				first[x] = y
			if sheet.get_pixel(keg.position.x + x, keg.position.y + y).a < 0.4:
				stray += 1
	assert_int(stray).is_equal(0)
	var mid := keg.size.x / 2
	assert_int(first[mid]).is_greater(int(first[first.keys().min() + 6]) + 12)
