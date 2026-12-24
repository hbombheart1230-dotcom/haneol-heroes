extends PilsalWindowRig
## 대장 둘 (적장 사냥): 화면 전체를 쓰는 수는 겹칠 때 끄고, 체력 띠는 대장마다 얇은 줄.


func _second(path: String) -> Enemy:
	var kit: EnemyData = load(path)
	var e := sp.spawn_at(kit, Vector2(260, 0))
	e.set_physics_process(false)
	BossStaging.attach(sp, e)
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	return e


## 모용희 눈보라 (화면을 가리는 수)는 혼자일 때만: 다른 대장이 같이 있으면 그 수를 미루고 다른 수로 바꾼다.
func test_whiteout_only_when_alone() -> void:
	var gust: EnemyAttackData = load("res://data/enemies/frenzy_skill/murongxi.tres").attack
	assert_bool(gust.debuff != null and gust.debuff.alone_only).is_true()
	var a := _open(load("res://data/enemies/yodong_murongxi.tres"), false, false)
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("혼자면 그대로 쓴다").is_false()
	assert_object(a.attack.data).is_same(gust)
	var b := _second("res://data/enemies/silla_relief_chief.tres")
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("둘이면 눈보라 없음").is_true()
	assert_object(a.attack.data.debuff).is_null()
	b.health.kill()
	a.attack.data = gust
	assert_bool(BossDebuff.defers(a)).override_failure_message("다른 대장이 쓰러지면 다시 쓴다").is_false()
	_drop()


## 체력 띠: 대장이 둘이면 대장마다 얇은 줄 하나씩 (나온 차례), 둘째 줄도 물결 줄 위에서 끝난다. 중장은 줄에 안 낀다.
func test_thin_health_rows_for_two_bosses() -> void:
	var a := _open(load("res://data/enemies/boss_general.tres"), false, false)
	assert_int(BossBarRows.bosses(get_tree()).size()).is_equal(1)
	var b := _second("res://data/enemies/silla_relief_chief.tres")
	var mid := sp.spawn_elite(Vector2(-200, 0), load("res://data/enemies/elite_warrior.tres"))
	if mid:
		mid.set_physics_process(false)
	assert_array(BossBarRows.bosses(get_tree())).is_equal([a, b])
	var r0 := BossBarRows.row_rect(0, 1080.0, 200.0, 118.0)
	var r1 := BossBarRows.row_rect(1, 1080.0, 200.0, 118.0)
	assert_float(r1.position.y - r0.end.y).is_greater(BossBarRows.GAUGE_UP)  # 둘째 줄 이름·게이지가 첫 줄 막대와 안 겹친다
	assert_float(r1.end.y).is_less(BossBarDrawer.TOP_FREE.y + BossBarDrawer.BAR_H + 20.0)  # 보통 띠의 단계 점 자리 안 = 물결 줄 위
	assert_int(BossBarRows.key([a, b] as Array[Enemy]).size()).is_greater(2)
	a.health.kill()
	assert_array(BossBarRows.bosses(get_tree())).is_equal([b])
	_drop()


## 두 대장의 예고는 같은 순간에 시작하지 않는다: 막 예고를 시작한 쪽이 있으면 다른 쪽이 남은 초만큼 기다린다.
func test_two_bosses_do_not_start_telling_together() -> void:
	var a := _open(load("res://data/enemies/boss_general.tres"), false, false)
	var b := _second("res://data/enemies/silla_relief_chief.tres")
	a.attack.state = EnemyAttack.State.WINDUP
	a.attack._windup_total = 1.0
	a.attack._timer = 0.9
	BossTurns.stagger([a, b], 0.4)
	assert_float(b.attack.hold_left).is_equal_approx(0.3, 0.01)
	b.attack.hold_left = 0.0
	a.attack._timer = 0.5  # 예고가 0.5초 지났다: 더 안 미룬다
	BossTurns.stagger([a, b], 0.4)
	assert_float(b.attack.hold_left).is_equal(0.0)
	a.attack.state = EnemyAttack.State.READY
	_drop()
