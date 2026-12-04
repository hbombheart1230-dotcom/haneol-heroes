extends GdUnitTestSuite
## 경복궁 목책 그림 (PalisadeArt, 사용자 2026-12-04 "여진 대장 막는 기구물이 아예 안 보임"): 붓 말뚝이 솟아 서고
## 수명 끝에 가라앉으며 옅어진다. 그림만 (몸 크기·충돌 그대로). 빨강 없음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 600)
	sp = auto_free(EnemySpawner.new())
	sp.target = player
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func _wall(life: float) -> Array:
	var w := sp.spawn_at(load("res://data/enemies/gyeongbok_palisade.tres"), Vector2.ZERO)
	w.set_physics_process(false)
	var l := Lifetime.attach(sp, w, life)
	l.set_physics_process(false)
	return [w, l]


func test_rises_stands_then_sinks_without_touching_the_body() -> void:
	var got := _wall(3.0)
	var w: Enemy = got[0]
	var l: Lifetime = got[1]
	var a := PalisadeArt.ensure(w)
	assert_object(PalisadeArt.ensure(w)).is_same(a)  # 하나만
	assert_object(a.life).is_same(l)
	a.set_process(false)
	assert_float(a.scale.y).is_less(0.2)  # 땅에서 시작
	a._process(PalisadeArt.RISE_TIME * 0.5)
	assert_float(a.scale.y).is_greater(0.5)
	a._process(PalisadeArt.RISE_TIME)
	assert_float(a.scale.y).is_equal_approx(1.0, 0.001)  # 섰다
	assert_vector(w.scale).is_equal(Vector2.ONE)  # 몸(충돌)은 그대로
	l.left = PalisadeArt.SINK_TIME * 0.5
	a._process(0.016)
	assert_float(a.scale.y).is_less(0.6)  # 가라앉는다
	assert_float(a.modulate.a).is_less(0.6)


func test_no_red_and_draws_in_one_batch() -> void:
	for c: Color in [PalisadeArt.WOOD, PalisadeArt.WOOD_DARK, PalisadeArt.HALO]:
		assert_bool(c.r > 0.55 and c.g < 0.3).is_false()  # 붉은색은 예고 전용
	var w: Enemy = _wall(3.0)[0]
	var a := PalisadeArt.ensure(w)
	a.queue_redraw()
	await get_tree().process_frame  # 그리다 오류 없이
	assert_bool(a._batch.indices.is_empty()).is_true()  # 모아 한 번에 내고 비움
