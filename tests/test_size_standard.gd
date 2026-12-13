extends GdUnitTestSuite
## 크기 기준표 (사용자 12-13, 네 영웅 평균 키 = 100, 사람 대장 160): 그림만 적 자료 art_scale배 + 3D 대장 고해상 — 그림·발 자리·그림자·체력띠는 따라가고
## 몸 판정(body_radius × size_mult)·칼 닿는 거리는 그대로. 기본·출시 = 지금+고해상, 시험 스위치 '지금'이면 끔.

const WAKI := preload("res://data/enemies/waegun_commander.tres")
const DRUM := preload("res://data/enemies/cc_beetle_drummer.tres")  # 구운 그림 중간 우두머리 예 (한산 북잡이는 12-13부터 3D)
const HANSAN := ["waegun_soldier", "waegun_gunner", "waegun_heavy", "waegun_captain", "waegun_drummer", "waegun_gunner_captain",
	"waegun_elite", "waegun_commander"]


func after_test() -> void:
	HitRecordLog.force = false
	GameSettings.test_toggles.erase("commander_size")
	TestToggles.restore_all()
	CommanderSize._data = null


func _spawn(d: EnemyData) -> Enemy:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 300)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	return e


func test_release_default_is_standard_art_only() -> void:
	assert_float(CommanderSize.art(WAKI)).is_equal(1.0)  # 판정 배율 그대로
	assert_float(CommanderSize.look(WAKI)).is_between(0.9, 1.0)  # 사람 대장 160 (네 영웅 평균 키 = 100, 메인 12-13): '지금'에 가깝게
	assert_float(CommanderSize.hires(WAKI)).is_between(2.6, 3.1)  # 대신 고해상 (S20 늘림 1.84 → 1.25 이하)
	assert_float(CommanderSize.hires(DRUM)).is_equal(0.0)
	assert_float(EnemySprite3D.live_data(WAKI).render_scale).is_equal(WAKI.hires_render_scale)
	for id in HANSAN:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_float(d.art_scale).is_between(0.6, 1.2)  # 북잡이(중간 120)는 0.69


func test_art_follows_but_hitbox_stays() -> void:
	var e := _spawn(DRUM)
	var mid := Enemy.ai_data().mid_boss_size_mult
	assert_float(e.size_mult).is_equal_approx(mid, 0.0001)  # 몸 판정 배율 그대로
	assert_float(e.art_mult).is_equal_approx(DRUM.art_scale, 0.0001)
	assert_float(EnemySprite.look(e)).is_equal_approx(mid * DRUM.art_scale, 0.0001)
	assert_float(e.sprite.scale.x).is_equal_approx(DRUM.sprite_scale * mid * DRUM.art_scale, 0.001)  # 그림은 줄고
	assert_float(e.body_radius * e.size_mult).is_equal_approx(DRUM.body_radius * mid, 0.01)  # 판정은 그대로
	e.free()


func test_now_switch_turns_standard_off() -> void:
	HitRecordLog.force = true
	GameSettings.test_toggles["commander_size"] = 1  # 지금
	TestToggles.apply()
	assert_float(CommanderSize.look(DRUM)).is_equal(1.0)
	assert_float(EnemySprite3D.live_data(WAKI).render_scale).is_equal(2.0)  # 지금: 고해상도 끔
	var e := _spawn(DRUM)
	assert_float(e.art_mult).is_equal(1.0)
	assert_float(e.sprite.scale.x).is_equal_approx(DRUM.sprite_scale * Enemy.ai_data().mid_boss_size_mult, 0.001)
	e.free()
	GameSettings.test_toggles["commander_size"] = 0  # 지금+고해상
	TestToggles.apply()
	assert_float(CommanderSize.look(DRUM)).is_equal_approx(DRUM.art_scale, 0.0001)


## 예열 리그 열쇠는 화면 배율까지 (고해상 스위치를 바꾸면 다른 열쇠 → 다른 크기 리그를 꺼내지 않는다, 클라우드 검토 12-13).
func test_warm_key_follows_render_scale() -> void:
	const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
	var hi := Warm.key(EnemySprite3D.live_data(WAKI))
	HitRecordLog.force = true
	GameSettings.test_toggles["commander_size"] = 1  # 지금 (고해상 끔)
	TestToggles.apply()
	var lo_d := EnemySprite3D.live_data(WAKI)
	var lo := Warm.key(lo_d)
	assert_str(lo).is_not_equal(hi)
	assert_float(lo_d.render_scale).is_equal(2.0)  # 원본 그대로
	GameSettings.test_toggles["commander_size"] = 0  # 지금+고해상으로 되돌림
	TestToggles.apply()
	var hi_d := EnemySprite3D.live_data(WAKI)
	assert_str(Warm.key(hi_d)).is_equal(hi)
	assert_float(lo_d.render_scale).is_equal(2.0)  # 공유 원본은 고치지 않는다 (고해상은 사본)
	assert_object(hi_d).is_not_same(lo_d)
	assert_str(EnemySprite3D.source_path(hi_d)).is_equal(lo_d.resource_path)
	var parked := Node.new()  # 고해상 배율로 숨겨 둔 리그 자리 (꺼내기가 배율별로 갈리는지)
	Warm._pool[Warm.key(hi_d)] = parked
	assert_object(Warm.take(lo_d)).is_null()  # 다른 배율 설정은 꺼내지 못한다
	assert_bool(Warm.pooled().has(Warm.key(hi_d))).is_true()
	Warm._pool.erase(Warm.key(hi_d))
	parked.free()
