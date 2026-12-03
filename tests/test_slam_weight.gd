extends GdUnitTestSuite
## 떨어지는 쇳덩이 추 (SlamWeight, 사용자 시험판 12 "보스 무게추 좀 멋있게 바꿔 주고, 너무 짧게 팍 나와"):
## 내려찍기 예고 동안 그림자 → 예고 뒤쪽에서 추가 하늘에서 내려와 치는 순간 닿음 → 쿵. 예고 시간·위력은 그대로,
## 바닥 예고가 안 보이는 판(지옥)은 그림자·추도 안 보이고 쿵만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GYEONG := preload("res://data/enemies/jurchen_chieftain.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _slam(e: Enemy) -> EnemyAttackData:
	for a: EnemyAttackData in _all(e.data):
		if a.drop_weight and a.kind == EnemyAttackData.Kind.SLAM:
			return a
	return null


func _all(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns, [d.attack] if d.attack else []]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func _boss_windup() -> Enemy:
	var e: Enemy = sp.spawn_at(GYEONG, Vector2.ZERO)
	e.set_physics_process(false)
	e.attack.data = _slam(e)
	player.global_position = Vector2(0, 200)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	return e


func _weight() -> SlamWeight:
	for c in sp.get_children():
		if c is SlamWeight:
			return c
	return null


## 네 전장 우두머리·정예의 맨 내려찍기에 추가 달렸다 (초충도 개구리는 몸이 뛰어 내려찍어 없음).
func test_data_has_weights_on_plain_slams() -> void:
	for path in ["res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/boss_general.tres",
			"res://data/enemies/jurchen_elite.tres", "res://data/enemies/waegun_elite.tres", "res://data/enemies/cc_mantis_captain.tres"]:
		var n := 0
		for a: EnemyAttackData in _all(load(path) as EnemyData):
			if a.drop_weight:
				assert_int(a.kind).is_equal(EnemyAttackData.Kind.SLAM)
				n += 1
		assert_int(n).override_failure_message(path).is_greater(0)
	var d: SlamWeightData = load("res://data/combat/slam_weight.tres")
	assert_float(d.appear_at).is_between(0.2, 0.8)
	assert_object(d.dust).is_not_null()


func test_weight_falls_and_lands_on_the_strike() -> void:
	var e := _boss_windup()
	SlamWeight.spawn(e)
	var w := _weight()
	assert_object(w).is_not_null()
	assert_vector(w.global_position).is_equal(e.attack.target_point)  # 예고 자리
	w._process(0.0)
	assert_float(w.fall_height()).is_equal(-1.0)  # 예고 처음엔 아직 하늘 밖
	var last := INF
	for k in [0.5, 0.7, 0.9, 1.0]:
		w._k = k
		var h := w.fall_height()
		assert_float(h).is_less(last)  # 점점 내려온다
		last = h
	assert_float(last).is_equal_approx(0.0, 0.01)  # 치는 순간 바닥
	SlamWeight.land(e)
	assert_float(w.landed).is_equal(0.0)
	assert_bool(e.has_meta(SlamWeight.META)).is_false()
	w._process(w.data.hold + w.data.fade + 0.01)
	assert_bool(w.is_queued_for_deletion()).is_true()


## 늦게 치기 (정예 버릇 LATE_STRIKE): 예고가 다 차도 한 박자 남았으면 추는 아직 공중 — 실제로 칠 때 닿는다 (독립 검토).
func test_late_hold_keeps_the_weight_up() -> void:
	var e := _boss_windup()
	e.attack.late_hold = 0.3
	SlamWeight.spawn(e)
	var w := _weight()
	e.attack.tick(e.attack.windup_left() + 0.01, e.global_position, player)  # 예고가 다 참 → 한 박자 붙잡음
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(e.attack.windup_ratio()).is_equal(1.0)
	w._process(0.0)
	assert_float(w.fall_height()).is_greater(0.0)  # 아직 닿지 않음
	e.attack.tick(0.2, e.global_position, player)
	w._process(0.0)
	assert_float(w.fall_height()).is_greater(0.0)
	assert_float(w.fall_height()).is_less(w.data.height * 0.5)  # 거의 다 내려옴


func test_cancelled_windup_drops_nothing() -> void:
	var e := _boss_windup()
	SlamWeight.spawn(e)
	var w := _weight()
	e.attack.cancel()
	w._process(0.016)
	assert_float(w.landed).is_less(0.0)
	w._process(0.2)
	assert_bool(w.is_queued_for_deletion()).is_true()


## 바닥 예고가 안 보이는 판 (지옥: 몸 예고만): 떨어지는 동안은 안 그리고, 닿는 순간 쿵은 보인다.
func test_hidden_floor_hides_the_fall() -> void:
	var ts := TellShowData.get_default()
	var keep := ts.mode_by_level.duplicate()
	ts.mode_by_level = PackedInt32Array([TellShowData.Mode.NONE])
	var e := _boss_windup()
	e.attack.tell_level = 0
	SlamWeight.spawn(e)
	var w := _weight()
	w._process(0.016)
	var seen_before := w._seen
	SlamWeight.land(e)
	ts.mode_by_level = keep  # 공유 기본값은 확인 전에 되돌린다 (실패해도 다른 시험에 남지 않게)
	assert_bool(seen_before).is_false()
	assert_bool(w._seen).is_true()


func test_plain_slam_without_weight_keeps_the_stamp() -> void:
	var e: Enemy = sp.spawn_at(GYEONG, Vector2.ZERO)
	e.set_physics_process(false)
	var plain := _slam(e).duplicate() as EnemyAttackData
	plain.drop_weight = null
	e.attack.data = plain
	player.global_position = Vector2(0, 200)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	assert_object(SlamWeight.spawn(e)).is_null()


## 풀린 추를 쥔 메타 (시험판 13 PC 디버그 'Trying to cast a freed object' 24번, 폰 SIGSEGV 후보):
## 추가 먼저 풀려도 다음 예고·치기가 풀린 것을 바꾸지 않고, 메타는 지워진다.
func test_weight_freed_first() -> void:
	var e := _boss_windup()
	SlamWeight.spawn(e)
	var w := _weight()
	assert_object(w).is_not_null()
	w.free()  # 추만 먼저 (판 정리·구역 넘기기)
	assert_bool(e.has_meta(SlamWeight.META)).is_false()  # 풀릴 때 메타를 지웠다
	e.set_meta(SlamWeight.META, Node2D.new())  # 지우지 못하고 남은 경우도
	var stale: Node2D = e.get_meta(SlamWeight.META)
	stale.free()
	assert_object(SlamWeight.held(e)).is_null()
	assert_bool(e.has_meta(SlamWeight.META)).is_false()
	e.set_meta(SlamWeight.META, Node2D.new())
	(e.get_meta(SlamWeight.META) as Node2D).free()
	SlamWeight.land(e)  # 오류 없이 넘어간다
	e.set_meta(SlamWeight.META, Node2D.new())
	(e.get_meta(SlamWeight.META) as Node2D).free()
	assert_object(SlamWeight.spawn(e)).is_not_null()  # 새로 만든다


## 주인이 먼저 풀림 (죽어 사라짐): 추는 조용히 사라지고 풀릴 때 주인을 건드리지 않는다.
func test_owner_freed_first() -> void:
	var e := _boss_windup()
	SlamWeight.spawn(e)
	var w := _weight()
	e.free()
	w._process(0.016)
	assert_float(w._gone).is_greater_equal(0.0)
	SlamWeight.land(e)  # 풀린 주인으로 불려도 넘어간다
	w.free()


## 같은 규칙의 다른 메타 노드 (MetaRef): 풀린 것은 null + 메타 지움.
func test_meta_ref_live() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	var n := Node2D.new()
	holder.set_meta(&"x", n)
	assert_object(MetaRef.live(holder, &"x")).is_same(n)
	n.free()
	assert_object(MetaRef.live(holder, &"x")).is_null()
	assert_bool(holder.has_meta(&"x")).is_false()
	assert_object(MetaRef.live(null, &"x")).is_null()
