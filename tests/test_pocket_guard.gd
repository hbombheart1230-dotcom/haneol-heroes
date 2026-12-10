extends GdUnitTestSuite
## 주머니 지킴 (PocketGuard·ReachField, 2026-12-04 사용자 폰 14.1 한산 물결 2): 오른쪽 위 짐 상자 너머 갑판 끝에 총수가 끼어 계속 쐈다.
## 영웅이 못 닿는 주머니: 등장 자리는 밖으로 옮기고, 거기서 쏘지 않으며, 오래 있으면 영웅 둘레로 다시 솟는다 (난수 안 씀).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GUNNER := "res://data/enemies/waegun_gunner.tres"
const HANSAN := "res://data/stages/hansan_1592.tres"
const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
## 사용자 화면의 총수 자리 (큰북 513,-1179 r121 · 궤짝 634,-992 · 오른쪽 갑판 끝 사이, 난이도 탐침 ① 630~690,-1080~-1150).
const HANSAN_POCKET := Vector2(645, -1110)

var sp: EnemySpawner
var player: Player
var obs: Obstacles


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, -400)
	var st := load(HANSAN) as StageTheme
	obs = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.walk_area = st.walk_area
	sp.pockets.obstacles = obs
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


## 그 자리는 영웅까지 궤짝에 가려 쏘지 못한다 (영웅은 비집고 들 수 있는 컵이라 '못 닿는 곳'은 아님). 갑판 가운데에서는 쏜다.
## 밖으로 옮기는 자리 계산은 주머니가 아니면 그대로.
func test_hansan_crate_spot_cannot_shoot() -> void:
	assert_bool(sp.pockets.can_shoot(HANSAN_POCKET)).is_false()
	assert_bool(sp.pockets.can_shoot(Vector2(0, -700))).is_true()
	assert_bool(sp.pockets.in_pocket(Vector2.ZERO)).is_false()
	assert_bool(sp.pockets.in_pocket(player.global_position)).is_false()
	assert_that(sp.pockets.out(Vector2.ZERO)).is_equal(Vector2.ZERO)


## 모든 무대·구역: 걸을 곳 칸 중 주머니는 조금뿐이고, 구역 들어오는 자리는 주머니가 아니다 (좁지만 영웅이 지나가는 길을 막지 않았는지).
func test_every_zone_pockets_are_small() -> void:
	for id: String in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var zones: Array = st.zones if not st.zones.is_empty() else [null]
		for zi in zones.size():
			var z: ZoneData = zones[zi]
			var area: PackedVector2Array = z.walk_area if z and z.walk_area.size() >= 3 else st.walk_area
			var circles: PackedVector3Array = st.map_blockers if z == null or z.background_path == "" else z.blockers
			var f := ReachField.build(circles, area, Rect2(-1200, -1600, 2400, 3200), Enemy.ai_data().pocket_hero_r)
			var inside := 0
			var pocket := 0
			for y in range(-1600, 1600, 32):
				for x in range(-1200, 1200, 32):
					var p := Vector2(x, y)
					if area.size() >= 3 and not WalkArea.contains(area, p):
						continue
					var blocked := false
					for c in circles:
						if p.distance_to(Vector2(c.x, c.y)) < c.z:
							blocked = true
					if blocked:
						continue
					inside += 1
					if f.in_pocket(p):
						pocket += 1
			var share := float(pocket) / maxf(inside, 1)
			prints("[pocket]", id, "zone", zi, "walk cells", inside, "pocket", pocket, "share %.3f" % share)
			assert_float(share).override_failure_message("%s zone %d pocket share %.3f" % [id, zi, share]).is_less(0.05)
			if z:
				assert_bool(f.in_pocket(z.entry)).override_failure_message("%s zone %d entry %s" % [id, zi, z.entry]).is_false()


## 가린 자리에서는 쏘기 예고를 시작하지 않는다. 트인 자리면 시작한다.
func test_no_shot_from_pocket() -> void:
	var e := sp.spawn_at(load(GUNNER) as EnemyData, HANSAN_POCKET)
	e.set_physics_process(false)
	e.global_position = HANSAN_POCKET  # spawn_at이 옮겼어도 끼인 자리를 본다 (밀려 들어간 것)
	assert_bool(e.attack.is_shoot()).is_true()
	assert_bool(e.attack.begin_windup(HANSAN_POCKET, player)).is_false()
	assert_bool(e.attack.begin_windup(Vector2(0, -700), player)).is_true()
	e.attack.cancel()  # 시작한 예고를 끝내 둔다 (남은 예고가 판 밖 노드를 남겨 orphan 1개로 잡혔다)


## 제자리에서 쏘던(다가가지 않는) 사수가 가린 채 unstick_secs 있으면 영웅 둘레로 솟는다. 생성기 난수 차례는 그대로.
func test_still_shooter_in_pocket_rises_near_hero() -> void:
	var e := sp.spawn_at(load(GUNNER) as EnemyData, HANSAN_POCKET)
	e.set_physics_process(false)
	e.global_position = HANSAN_POCKET
	var ai := Enemy.ai_data()
	var rng_before := sp.rng.state
	for i in int(ceil(ai.unstick_secs / 0.1)) - 2:
		e.unstick.tick(e, 0.1, Vector2.ZERO)
	assert_int(e.unstick.moved).is_equal(0)
	for i in 4:
		e.unstick.tick(e, 0.1, Vector2.ZERO)
	assert_int(e.unstick.moved).is_equal(1)
	assert_int(sp.rng.state).is_equal(rng_before)
	assert_float(e.global_position.distance_to(player.global_position)).is_less_equal(630.0)  # 영웅 둘레 등장 거리 (넓힌 둘레까지)


## 등장 자리 고르기: 주머니에 떨어지면 밖으로 (돌린 난수 수는 같다 — 뒤 등장 자리가 그대로).
func test_spawn_point_leaves_pocket() -> void:
	for s in 200:
		sp.rng.seed = s
		var p := SpawnPlace.near_point(sp, Vector2(560, -1000), 40.0, 160.0)
		assert_bool(sp.pockets.in_pocket(p)).override_failure_message("seed %d at %s" % [s, p]).is_false()


## 대형 총수도 가린 채 제자리 unstick_secs면 대형에서 빠져 영웅 둘레로 솟는다 (상자 뒤에 서 있지 않게). 다시 혼자 겨눌 수 있다.
func test_hidden_formation_gunner_leaves_and_rises() -> void:
	var e := sp.spawn_at(load(GUNNER) as EnemyData, HANSAN_POCKET)
	e.set_physics_process(false)
	e.global_position = HANSAN_POCKET
	var fd := FormationData.new()
	fd.count = 3
	var f := FormationBrain.new(fd, sp, HANSAN_POCKET, Vector2.DOWN)
	f.join(e, 1)
	assert_bool(e.attack.start_check.is_valid()).is_true()
	var ai := Enemy.ai_data()
	for i in int(ceil(ai.unstick_secs / 0.1)) + 2:
		e.unstick.tick(e, 0.1, Vector2.ZERO)
	assert_int(e.unstick.moved).is_equal(1)
	assert_object(e.formation).is_null()
	assert_int(e.formation_slot).is_equal(-1)
	assert_bool(f.members.has(e)).is_false()
	assert_bool(e.attack.start_check.is_valid()).is_false()

