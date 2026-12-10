extends GdUnitTestSuite
## 예고 보이기 (12-07, 사용자 "1·2물결에 저 위에서 뜬금없이 죽는 것"): 글 띠 밑에 예고가 있으면 옅게, 첫 띠 동안은 예고를 미루고,
## 영웅 가까운 예고는 채움을 위 층에. 판정·피해는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _enemy(at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/chaser.tres")
	add_child(e)
	e.global_position = at
	return e


func test_band_dims_only_when_a_tell_is_under_it() -> void:
	var c: Node2D = auto_free(Node2D.new())
	add_child(c)
	var e: Enemy = auto_free(_enemy(Vector2(200, 300)))
	await get_tree().process_frame
	var band := Rect2(0, 250, 720, 120)
	assert_float(TellUnderUi.alpha_for(c, band)).is_equal(1.0)  # 예고 없음
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.target_point = e.global_position
	assert_float(TellUnderUi.alpha_for(c, band)).is_equal(TellUnderUi.DIM)
	e.global_position = Vector2(200, 900)
	e.attack.target_point = e.global_position
	assert_float(TellUnderUi.alpha_for(c, band)).is_equal(1.0)  # 띠 밖


func test_hold_only_delays_attacks_not_started() -> void:
	var a: Enemy = auto_free(_enemy(Vector2(0, 0)))
	var b: Enemy = auto_free(_enemy(Vector2(50, 0)))
	await get_tree().process_frame
	b.attack.state = EnemyAttack.State.WINDUP
	var b_hold := b.attack.hold_left
	TellUnderUi.hold_attacks(get_tree(), 1.5)
	assert_float(a.attack.hold_left).is_greater_equal(1.5)
	assert_float(b.attack.hold_left).is_equal(b_hold)  # 이미 시작한 예고는 그대로


func test_near_hero_fill_goes_on_top_layer() -> void:
	var p: Node2D = auto_free(Node2D.new())
	add_child(p)
	var e: Enemy = auto_free(_enemy(Vector2(0, 0)))
	e.target = p
	await get_tree().process_frame
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.target_point = Vector2(400, 0)
	p.global_position = Vector2(Enemy.ai_data().tell_near_top_px * 0.5, 0)
	assert_bool(EnemyArt.fill_on_top(e)).is_true()
	p.global_position = Vector2(-Enemy.ai_data().tell_near_top_px * 2.0, 0)
	assert_bool(EnemyArt.fill_on_top(e)).is_false()
	e.attack.state = EnemyAttack.State.READY
	p.global_position = Vector2.ZERO
	assert_bool(EnemyArt.fill_on_top(e)).is_false()  # 예고 없으면 위 층 없음
	var rim := e.get_node_or_null(^"TelegraphRim") as TelegraphRim
	assert_object(rim).is_not_null()
	assert_int(rim.fill_top.z_index).is_equal(-1)  # 테(22) 바로 밑, 효과(≤20) 위


## 화면 밖 쏘기 예고: 가장자리 안쪽에 쐐기, 화면 안이거나 쏘기가 아니면 없음.
func test_offscreen_shooter_gets_an_edge_wedge() -> void:
	var p: Node2D = auto_free(Node2D.new())
	add_child(p)
	p.global_position = Vector2(200, 200)
	var cue: OffscreenShotCue = auto_free(OffscreenShotCue.new())
	cue.player = p
	add_child(cue)
	cue.size = Vector2(720, 1280)
	var e: Enemy = auto_free(_enemy(Vector2(-300, 200)))
	await get_tree().process_frame
	e.attack.data = load("res://data/enemies/archer.tres").attack
	e.attack.state = EnemyAttack.State.WINDUP
	var m := cue.marks()
	assert_int(m.size()).is_equal(1)
	assert_float((m[0][0] as Vector2).x).is_equal_approx(OffscreenShotCue.INSET, 0.5)  # 왼쪽 가장자리
	e.global_position = Vector2(300, 200)  # 화면 안
	assert_int(cue.marks().size()).is_equal(0)
	e.global_position = Vector2(-300, 200)
	e.attack.data = load("res://data/enemies/chaser.tres").attack  # 쏘기가 아님
	assert_int(cue.marks().size()).is_equal(0)


func test_edge_point_stays_inside() -> void:
	var r := Rect2(34, 34, 652, 1212)
	var at := OffscreenShotCue.edge_point(Vector2(360, 640), Vector2(360, -400), r)
	assert_float(at.y).is_equal_approx(34.0, 0.01)
	assert_float(at.x).is_equal_approx(360.0, 0.01)


## 첫 띠 동안은 tick 밖에서 바로 여는 예고(대형 일제 겨눔·맞서기)도 시작 않고, 띠가 사라지면 저절로 풀린다.
func test_banner_blocks_direct_windups_then_expires() -> void:
	var p: Player = auto_free(Player.new())  # 띠 검사는 영웅을 쓰기 전에 돌려준다
	var e: Enemy = auto_free(_enemy(Vector2(40, 0)))
	await get_tree().process_frame
	TellUnderUi.mark_banner()
	assert_bool(e.attack.begin_windup(e.global_position, p)).is_false()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(TellUnderUi.banner_holding()).is_false()


## 띠를 띄운 HUD(또는 그 판)가 지워질 참이면 같은 프레임이라도 멈춤이 풀린다 (다음 판·시험의 예고를 막지 않게).
func test_banner_hold_ends_with_its_hud() -> void:
	var root: Node = Node.new()
	var hud: Node = Node.new()
	root.add_child(hud)
	add_child(root)
	TellUnderUi.mark_banner(hud)
	assert_bool(TellUnderUi.banner_holding()).is_true()
	root.queue_free()
	assert_bool(TellUnderUi.banner_holding()).is_false()
	TellUnderUi.mark_banner()
	assert_bool(TellUnderUi.banner_holding()).is_true()  # 주인 없이 부르면 예전처럼 프레임만 본다
	TellUnderUi.clear_banner_for_test()
