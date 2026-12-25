extends GdUnitTestSuite
## 벽에 눌린 적장도 돌진한다 (12-25 독립 검토 작음 ①): 돌진 문턱(EnemyAIData.rush_screen_inset)이 전장 벽 안쪽 여백(정원 둘의 왼벽 18px)보다 크면,
## 카메라가 지도 끝에 막혀 벽 앞에 선 적장이 화면 안에 있어도 영영 예고를 못 시작한다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MANTIS := "res://data/enemies/cc2_bamboo_mantis.tres"
const GARDENS := ["chochungdo2_garden", "mukpodo_garden"]


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


func _areas(st: StageTheme) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not st.walk_area.is_empty():
		out.append(st.walk_area)
	for z in st.zones:
		if z and not z.walk_area.is_empty():
			out.append(z.walk_area)
	return out


## 이 적의 첫 돌진 (단계 공격 목록에서).
static func _rush_of(d: EnemyData) -> EnemyAttackData:
	for ph: BossPhaseData in d.phases:
		for a: EnemyAttackData in ph.patterns:
			if a.kind == EnemyAttackData.Kind.CHARGE:
				return a
	return null


## 모든 전장·구역: 걸을 수 있는 가장 바깥 자리(좌우)가 지도 끝에서 돌진 문턱보다 더 안쪽이다. 위아래는 카메라가 지도 밖까지 넓어 볼 것 없다.
func test_every_side_wall_leaves_room_for_the_rush() -> void:
	var inset := Enemy.ai_data().rush_screen_inset
	var narrow := INF
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		if not st.background_rect.has_area():
			continue
		for area in _areas(st):
			for p in area:
				var gap := minf(p.x - st.background_rect.position.x, st.background_rect.end.x - p.x)
				narrow = minf(narrow, gap)
				assert_float(gap).override_failure_message("%s 벽 여백 %.0f ≤ 돌진 문턱 %.0f" % [sid, gap, inset]).is_greater(inset)
	assert_float(narrow).is_less(30.0)  # 좁은 벽을 정말 보았다


## 정원 둘의 왼벽: 카메라가 지도 끝에 막힌 채, 벽에 눌린 사마귀 정예가 돌진 예고를 시작한다.
func test_mantis_pinned_to_the_west_wall_still_rushes() -> void:
	for sid: String in GARDENS:
		var st := DodgeBuild.stage(sid)
		var wall := Vector2(INF, 0.0)
		for p in st.walk_area:
			if p.x < wall.x:
				wall = p
		wall.y = 0.0
		var hero: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		hero.add_child(h)
		add_child(hero)
		hero.set_physics_process(false)
		hero.global_position = wall + Vector2(150.0, 0.0)
		var cam := hero.get_node_or_null("Camera2D") as Camera2D
		if cam == null:
			cam = Camera2D.new()
			hero.add_child(cam)
		cam.limit_left = int(st.background_rect.position.x)
		cam.limit_right = int(st.background_rect.end.x)
		cam.make_current()
		cam.reset_smoothing()
		cam.force_update_scroll()
		var sp: EnemySpawner = auto_free(EnemySpawner.new())
		sp.target = hero
		sp.horde_enabled = false
		add_child(sp)
		sp.set_process(false)
		sp.set_physics_process(false)
		var left := CameraView.center(cam).x - sp.view_half().x
		assert_float(left).override_failure_message("%s 카메라가 지도 끝에 막히지 않음 %.0f" % [sid, left]).is_equal_approx(st.background_rect.position.x, 1.0)
		for mode in 3:
			var e: Enemy = ENEMY_SCENE.instantiate()
			e.data = load(MANTIS)
			e.difficulty_mode = mode
			sp.add_child(auto_free(e))
			e.set_physics_process(false)
			e.global_position = wall
			e.attack.data = _rush_of(e.data)  # 첫 공격은 땅굴이라 돌진을 쥐여 준다
			assert_bool(PocketGuard.rushes(e)).is_true()
			assert_bool(e.attack.begin_windup(wall, hero)).override_failure_message("%s 난이도 %d 벽에서 돌진 못 함" % [sid, mode]).is_true()
			e.attack.cancel()
			assert_bool(PocketGuard.shot_ok(Vector2(left + Enemy.ai_data().rush_screen_inset - 4.0, 0.0), e)).is_false()  # 문턱 바깥은 여전히 막힌다
		hero.remove_child(cam)
		cam.queue_free()
