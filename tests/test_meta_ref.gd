extends GdUnitTestSuite
## 메타 노드 안전하게 꺼내기 (MetaRef, 시험판 13 'Trying to cast a freed object' → 폰 SIGSEGV와 같은 꼴):
## 풀린 것은 null + 메타 지움, 없는 키·풀린 주인도 오류 없이 null. BossChaseDash·EnemyDeathPose가 쓴다.


func test_live_and_freed() -> void:
	var holder: Node2D = auto_free(Node2D.new())
	var n := Node2D.new()
	holder.set_meta(&"x", n)
	assert_object(MetaRef.live(holder, &"x")).is_same(n)
	n.free()
	assert_object(MetaRef.live(holder, &"x")).is_null()
	assert_bool(holder.has_meta(&"x")).is_false()
	assert_object(MetaRef.live(holder, &"none")).is_null()
	assert_object(MetaRef.live(null, &"x")).is_null()


func test_freed_holder() -> void:
	var holder := Node2D.new()
	holder.set_meta(&"x", holder)
	holder.free()
	assert_object(MetaRef.live(holder, &"x")).is_null()  # 풀린 주인을 넘겨도 인자 검사에서 멈추지 않는다


## 우두머리 내닫기 노드가 먼저 풀려도 속도·끊기가 풀린 것을 바꾸지 않는다.
func test_chase_dash_freed_first() -> void:
	var e: Enemy = auto_free(Enemy.new())
	var c := BossChaseDash.new()
	e.set_meta(BossChaseDash.META, c)
	c.free()
	assert_vector(BossChaseDash.velocity_of(e)).is_equal(Vector2.INF)
	BossChaseDash.interrupt(e)
	assert_bool(e.has_meta(BossChaseDash.META)).is_false()
	var p := EnemyDeathPose.new()
	e.set_meta(EnemyDeathPose.META, p)
	p.free()
	assert_object(EnemyDeathPose.of(e)).is_null()
