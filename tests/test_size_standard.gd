extends GdUnitTestSuite
## 크기 기준표 (사용자 12-13, 네 영웅 평균 키 = 100, 사람 대장 160): 그림만 적 자료 art_scale배 + 3D 대장 고해상 — 그림·발 자리·그림자·체력띠는 따라가고
## 몸 판정(body_radius × size_mult)·칼 닿는 거리는 그대로. 기본·출시 = 지금+고해상 (12-14 스위치 접음).

const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
## 구운 그림 중간 우두머리 예: 12-15부터 중장은 모두 3D라 구르미 사본에 3D 설정 이름이 없는 id·고해상 0을 준다.
static var DRUM: EnemyData = _baked_mid()


static func _baked_mid() -> EnemyData:
	var d := (load("res://data/enemies/cc_beetle_drummer.tres") as EnemyData).duplicate() as EnemyData
	d.id = &"test_baked_mid"
	d.hires_render_scale = 0.0
	return d
const HANSAN := ["waegun_soldier", "waegun_gunner", "waegun_heavy", "waegun_captain", "waegun_drummer", "waegun_gunner_captain",
	"waegun_elite", "waegun_commander"]


func after_test() -> void:
	CommanderSize._data = null
	Warm.clear_current()  # 시험이 넣은 숨긴 리그 자리도 (중간에 실패해도 남지 않게)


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
	assert_float(CommanderSize.look(WAKI)).is_between(1.1, 1.15)  # 키 표 (사용자 12-15): 몸(깃대 뺌) 165 = 사람 대장 155~168 안
	assert_float(CommanderSize.hires(WAKI)).is_between(3.2, 3.5)  # 키운 만큼 고해상도 같은 비율 (S20 늘림 1.25 이하 그대로)
	assert_float(CommanderSize.hires(DRUM)).is_equal(0.0)
	assert_float(EnemySprite3D.live_data(WAKI).render_scale).is_equal(WAKI.hires_render_scale)
	for id in HANSAN:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_float(d.art_scale).is_between(0.6, 1.2)  # 북잡이(중간 120)는 0.69


func test_art_follows_but_hitbox_stays() -> void:
	var e := _spawn(DRUM)
	var mid := Enemy.ai_data().mid_boss_size_mult
	assert_float(e.size_mult).is_equal_approx(mid, 0.0001)  # 몸 판정 배율 그대로
	var look := DRUM.art_scale * CommanderSize.tier(DRUM)  # 중장 조금 크게 (12-13) 포함
	assert_float(e.art_mult).is_equal_approx(look, 0.0001)
	assert_float(EnemySprite.look(e)).is_equal_approx(mid * look, 0.0001)
	assert_float(e.sprite.scale.x).is_equal_approx(DRUM.sprite_scale * mid * look, 0.001)  # 그림은 줄고
	assert_float(e.body_radius * e.size_mult).is_equal_approx(DRUM.body_radius * mid, 0.01)  # 판정은 그대로
	e.free()


## 예열 리그 열쇠는 화면 배율까지 (고해상 사본과 원본은 다른 열쇠 → 다른 크기 리그를 꺼내지 않는다, 클라우드 검토 12-13).
func test_warm_key_follows_render_scale() -> void:
	var hi_d := EnemySprite3D.live_data(WAKI)
	var hi := Warm.key(hi_d)
	var lo_d: Live3DHeroData = load(EnemySprite3D.data_path(WAKI.id))  # 고해상 전 원본 (render_scale 2)
	var lo := Warm.key(lo_d)
	assert_str(lo).is_not_equal(hi)
	assert_float(lo_d.render_scale).is_equal(2.0)  # 원본 그대로
	assert_str(Warm.key(EnemySprite3D.live_data(WAKI))).is_equal(hi)
	assert_float(lo_d.render_scale).is_equal(2.0)  # 공유 원본은 고치지 않는다 (고해상은 사본)
	assert_object(hi_d).is_not_same(lo_d)
	assert_str(EnemySprite3D.source_path(hi_d)).is_equal(lo_d.resource_path)
	var parked: Node = auto_free(Node.new())  # 고해상 배율로 숨겨 둔 리그 자리 (꺼내기가 배율별로 갈리는지)
	Warm._pool[Warm.key(hi_d)] = [parked]  # 설정마다 여러 개 (12-15 정예 리그 다시 쓰기)
	assert_object(Warm.take(lo_d)).is_null()  # 다른 배율 설정은 꺼내지 못한다
	assert_bool(Warm.pooled().has(Warm.key(hi_d))).is_true()
	Warm._pool.erase(Warm.key(hi_d))


## 동작 묶음은 배율과 무관 (클라우드 검토 확인 필요 답): 고해상 사본과 원본이 같은 열쇠·같은 동작 길이를 쓴다.
func test_anim_library_is_shared_across_render_scales() -> void:
	const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
	var hi_d := EnemySprite3D.live_data(WAKI)
	var base: Live3DHeroData = load(EnemySprite3D.data_path(WAKI.id))
	assert_float(hi_d.render_scale).is_not_equal(base.render_scale)
	assert_str(Lib._key(hi_d)).is_equal(Lib._key(base))
	assert_array(hi_d.clips).is_equal(base.clips)  # 동작 구간·길이 그대로 (배율만 다름)
	assert_float(hi_d.ortho_size).is_equal(base.ortho_size)


## 스프라이트 없는 적에서도 몸무게가 안전 (클라우드 검토 확인 필요 답).
func test_gait_is_safe_without_sprite() -> void:
	var e: Enemy = auto_free(Enemy.new())
	e.data = DRUM
	e.velocity = Vector2(100, 0)
	EnemyGait.tick(e, 0.05, true)
	var p := EnemyGait.pose(e)
	assert_vector(p[0] as Vector2).is_equal(Vector2.ONE)
	assert_float(float(p[1])).is_equal(0.0)
