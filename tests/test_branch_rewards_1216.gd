extends GdUnitTestSuite
## 광개토·세종·사임당 갈래 간판 변형 6장 (메인 12-16, 순신 3f7dcfc99와 같은 6장째 규칙):
## 벼락 길·땅 가르기 / 떠도는 별·스물여덟 자 / 먹 튀김·꽃벌 — 데이터(BranchDef.reward)와 효과.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const SJ := preload("res://data/heroes/sejong.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const WANT := {
	"sejong": {&"star": &"orbit_stars", &"letter": &"glyph_burst"},
}

var enemies: Array = []
var ctx: SkillContext
var player: Player


func before_test() -> void:
	enemies = []
	ctx = null


func after_test() -> void:
	for c in get_children():
		if c is Projectile or c is DamageZone or c is OrbitGlyphs or c is SummonCritter:
			remove_child(c)
			c.free()


func _ctx(hero: HeroData) -> SkillContext:
	player = Player.new()
	player.hero = hero.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	player.facing = Vector2.RIGHT
	var c := SkillContext.new()
	c.player = player
	c.world = self
	c.projectile_scene = PROJECTILE_SCENE
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return enemies
	ctx = c
	return c


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


func test_each_branch_has_its_sixth_card_reward() -> void:
	for hero: HeroData in [SJ]:  # 광개토·사임당 것은 큰 변형 더미로 옮김 (패 v4, test_cards_v4_gw_sa)
		var want: Dictionary = WANT[String(hero.id)]
		for br in hero.upgrade_pool.branches:
			assert_object(br.reward).override_failure_message("%s %s 간판 없음" % [hero.id, br.id]).is_not_null()
			assert_int(br.reward_at).is_equal(6)
			assert_str(String(br.reward.id)).is_equal(String(want[br.id]))
			assert_str(String(br.reward.branch)).is_equal(String(br.id))
			assert_int(br.reward.max_stacks).is_equal(1)
			assert_bool(hero.upgrade_pool.upgrades.has(br.reward)).is_false()  # 뽑기 더미 밖 (BranchReward.inject가 넣는다)
			assert_bool(br.reward.icon != null).is_true()
			for m in br.reward.mods:
				var obj: Object = hero.kit.get(m.target)
				assert_bool(obj != null and m.property in obj).override_failure_message("%s.%s" % [m.target, m.property]).is_true()
				assert_float(float(obj.get(m.property))).is_equal(0.0)  # 간판 전에는 꺼짐


## 옮긴 간판 셋은 큰 변형 더미에 있고, 갈래 여섯째 장으로는 더 안 나온다 (패 v4 12-24).
func test_moved_rewards_are_majors_now() -> void:
	for row: Array in [[GW, &"path_bolts"], [GW, &"earth_split"], [SA, &"ink_splash"]]:
		var hero: HeroData = row[0]
		assert_bool(hero.major_pool.upgrades.any(func(u: UpgradeDef) -> bool: return u.id == row[1])).override_failure_message(String(row[1])).is_true()
	assert_object(BranchReward.due(GW.upgrade_pool, {&"quake_wide": 3, &"quake_heavy": 3})).is_null()


func test_path_bolts_strike_along_the_dash_path() -> void:
	var c := _ctx(GW)
	var trail: ThunderTrailSkill = player.hero.kit.dash
	_enemy_at(Vector2(60, 0))
	_enemy_at(Vector2(140, 0))  # 둘 다 줄기 네댓 개의 번짐 안
	assert_int(trail.path_strike(c, Vector2.ZERO, Vector2(600, 0))).is_equal(0)
	trail.path_bolts = 5
	# 줄기 번짐이 겹쳐도 한 적은 한 줄기만 (독립 검토 12-16: 가운데 적이 4~5번 맞았다)
	assert_int(trail.path_strike(c, Vector2.ZERO, Vector2(200, 0))).is_equal(2)


func test_earth_split_hits_enemies_on_the_cracks_outside_the_ring() -> void:
	var c := _ctx(GW)
	var q: QuakeSkill = player.hero.kit.tap
	var on_line := _enemy_at(Vector2.from_angle(PI * 0.25) * 280.0)  # 바라보는 쪽(오른쪽) 기준 +45도 줄 위, 원 바깥
	var off_line := _enemy_at(Vector2(280, 0))  # 줄 사이
	var hp_on: int = on_line.health.current
	var hp_off: int = off_line.health.current
	assert_int(q.split(c, Vector2.ZERO, [] as Array[Enemy])).is_equal(0)
	q.split_lines = 4
	assert_int(q.split(c, Vector2.ZERO, [] as Array[Enemy])).is_equal(1)
	assert_int(on_line.health.current).is_less(hp_on)
	assert_int(off_line.health.current).is_equal(hp_off)


func test_orbit_stars_circle_the_hero_and_replace_old_ones() -> void:
	var c := _ctx(SJ)
	var m: MeteorSkill = player.hero.kit.dash
	assert_object(m.orbit(c)).is_null()
	m.orbit_stars = 3
	var o := m.orbit(c)
	assert_object(o).is_not_null()
	assert_int(o.glyph_positions().size()).is_equal(3)
	assert_object(o.star_art).is_not_null()
	m.orbit(c)
	var alive := get_children().filter(func(n: Node) -> bool: return n is OrbitStars and not n.is_queued_for_deletion())
	assert_int(alive.size()).is_equal(1)  # 겹쳐 쌓이지 않음


func test_glyph_burst_fires_twenty_eight_letters() -> void:
	var c := _ctx(SJ)
	var j: JeongeumSkill = player.hero.kit.tap
	assert_int(j.burst(c, Vector2(50, 0))).is_equal(0)
	j.burst_glyphs = 28
	assert_int(j.burst(c, Vector2(50, 0))).is_equal(28)
	var shots := get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_int(shots.size()).is_equal(28)
	var letters := {}
	for p: Projectile in shots:
		letters[p.glyph] = true
		assert_object(p.glyph_color).is_equal(UiStyle.GOLD)  # 정음진 금빛 (사용자 12-16 예외 "이전이 나아")
	assert_int(letters.size()).is_equal(28)  # 스물여덟 자가 다 다르다
	assert_int(j.burst_letters.length()).is_equal(28)


func test_ink_splash_throws_four_drops() -> void:
	var c := _ctx(SA)
	var ink: InkBleedSkill = player.hero.kit.dash
	assert_int(ink.splash(c, Vector2.ZERO, Vector2(200, 0))).is_equal(0)
	ink.splash_drops = 4
	assert_int(ink.splash(c, Vector2.ZERO, Vector2(200, 0))).is_equal(4)


func test_flower_bees_fly_from_the_plum() -> void:
	var c := _ctx(SA)
	var plum: PlumBlossomSkill = player.hero.kit.counter
	assert_int(plum.bees(c, Vector2.ZERO)).is_equal(0)
	plum.flower_bees = 4
	assert_int(plum.bees(c, Vector2.ZERO)).is_equal(4)
	var bees := get_children().filter(func(n: Node) -> bool: return n is SummonCritter)
	assert_int(bees.size()).is_equal(4)
	for b: SummonCritter in bees:
		assert_bool(b.is_in_group(CritterSkill.GROUP)).is_false()  # 풀벌레 무리 수에 안 넣음


## 겹침 상한으로 고리가 일찍 지워져도 스물여덟 자는 나간다 (독립 검토 12-16: 잇단 정음진이 고리를 늘 지워 안 나왔다).
func test_glyph_burst_fires_when_ring_is_trimmed() -> void:
	var c := _ctx(SJ)
	var j: JeongeumSkill = player.hero.kit.tap
	j.burst_glyphs = 28
	j.max_rings = 1
	j.outer_radius = 0.0
	j.cast(c, 0.0)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(0)
	j.cast(c, 0.0)  # 앞 고리를 지운다 → 그 자리에서 글자가 나간다
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(28)
