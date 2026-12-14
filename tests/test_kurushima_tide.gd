extends GdUnitTestSuite
## 명량 "물살이 돌아선다" (TideLinger, 4기술 12-13부터 뽑기 꺾인 물살)와 대장기 (EnemyData.break_reels_owner, 중장 ny_flagship_captain도 씀):
## 둘 다 우두머리를 휘청이게 한다 (BossReel). 구루시마 지옥 단계에서 대장기는 뺐으니 대장기 시험은 같은 깃발 데이터로 직접 세운다.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
const ANY := "res://data/enemies/draw/myeongnyang/sekibune.tres"
const FLAG := "res://data/enemies/kurushima_flag.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _turned_mark() -> BossMarkData:
	var d := load(BOSS) as EnemyData
	for a: EnemyAttackData in d.boss_feel.draw_pool.skills:
		if a.marks and a.marks.linger > 0.0:
			return a.marks
	return null


## 대장기 세우기 (예전 구루시마 지옥 K_flag와 같은 값).
static func _flag_attack() -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.radius = 150.0
	a.damage = 10
	a.spawn_on_strike = load(FLAG)
	a.spawn_cap = 1
	return a


## 띠 하나를 영웅 자리에 놓고 터뜨린다 (보스는 (0,0), 영웅은 (0,300), 띠는 가로).
func _strike_band(e: Enemy, p: Player, sp: EnemySpawner) -> BossMark:
	var m := BossMark.new()
	m.data = _turned_mark()
	m.source = e
	m.player = p
	m.damage = 20
	m.dir = Vector2.RIGHT
	sp.add_child(m)
	m.global_position = p.global_position
	m._strike()
	return m


func _lingers(sp: EnemySpawner) -> Array:
	return sp.get_children().filter(func(c: Node) -> bool: return c is TideLinger)


func test_turned_tide_lingers_and_reels_the_boss_who_walks_in() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	_strike_band(e, p, sp)
	var ls := _lingers(sp)
	assert_int(ls.size()).is_equal(1)
	var t: TideLinger = ls[0]
	t._physics_process(0.1)  # 우두머리는 띠 밖 (300px 떨어짐): 그대로
	assert_bool(e.is_stunned()).is_false()
	assert_bool(t.is_queued_for_deletion()).is_false()
	var hp := p.health.current
	e.global_position = Vector2(200, 300)  # 띠 안으로 걸어 들어옴
	t._physics_process(0.1)
	assert_bool(t.reeled).is_true()
	assert_bool(e.is_stunned()).is_true()
	assert_float(e._stun_left).is_greater_equal(_turned_mark().owner_reel - 0.01)
	assert_bool(t.is_queued_for_deletion()).is_true()  # 한 번만
	assert_int(p.health.current).is_equal(hp)  # 남은 물살은 영웅을 더 치지 않는다


func test_turned_tide_fades_without_the_boss() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	_strike_band(e, r[1], r[2])
	var t: TideLinger = _lingers(r[2])[0]
	t._physics_process(_turned_mark().linger + 0.1)
	assert_bool(t.is_queued_for_deletion()).is_true()
	assert_bool(t.reeled).is_false()
	assert_bool(e.is_stunned()).is_false()


func test_plain_tide_does_not_linger() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var m := BossMark.new()
	m.data = (load(BOSS) as EnemyData).boss_feel.draw_pool.skills.filter(func(a: EnemyAttackData) -> bool: return a.draw_name == "물살 띠")[0].marks
	m.source = r[0]
	m.player = r[1]
	r[2].add_child(m)
	m._strike()
	assert_int(_lingers(r[2]).size()).is_equal(0)


func test_tide_linger_is_not_red() -> void:
	var c := _turned_mark().linger_color
	assert_bool(c.b > c.r and c.g > c.r).is_true()  # 물빛: 붉은 인주는 예고 전용


func test_breaking_the_hell_flag_reels_the_boss() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	var flag_atk := _flag_attack()
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, flag_atk)
	e.attack.cancel()  # 보스 틀 (4기술 12-13): 예고 중 휘청은 친 뒤로 밀림 (SwingThrough) — 세운 뒤 쉬는 때에 꺾는다
	var flags := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"kurushima_flag")
	assert_int(flags.size()).is_equal(1)
	assert_bool(e.is_stunned()).is_false()
	(flags[0] as Enemy).health.kill()
	assert_bool(e.is_stunned()).is_true()
	assert_float(e._stun_left).is_greater_equal(flag_atk.spawn_on_strike.break_reels_owner - 0.01)


func test_reel_skips_dead_boss() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	e.health.kill()
	assert_bool(BossReel.reel(e, 1.0)).is_false()


func test_reel_waits_out_the_phase_change() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	e.phase_invuln = 1.0
	assert_bool(BossReel.reel(e, 1.0)).is_false()
	e.phase_invuln = 0.0
	assert_bool(BossReel.reel(e, 1.0)).is_true()


func test_flag_broken_after_the_boss_is_gone_is_quiet() -> void:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var sp: EnemySpawner = r[2]
	var flag_atk := _flag_attack()
	e.attack.begin_windup(e.global_position, r[1])
	EnemyActions.plant(e, flag_atk)
	var flag: Enemy = sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"kurushima_flag")[0]
	sp.remove_child(e)
	e.free()
	flag.health.kill()  # 오류 없이 지나간다
	assert_bool(flag.health.is_dead()).is_true()
