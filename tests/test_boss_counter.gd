extends GdUnitTestSuite
## 우두머리 카운터 신호 (BossCounter, 사용자 12-08): counter_cue 공격의 예고가 시작되면 금빛 창 (0.4~0.6초, 빨강 아님) —
## 몸이 금빛으로 번쩍, 영웅 반격 단추가 열리고, 창 안에 반격 기술이 맞으면 무력화 게이지가 크게 깎이고 휘청한다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const DIR := "res://data/enemies/"

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _cue_attack(d: EnemyData) -> EnemyAttackData:
	for a: EnemyAttackData in d.patterns:
		var x := a  # 와키자카는 3연 베기 셋째 (12-13)
		for i in 8:
			if x == null:
				break
			if x.counter_cue:
				return x
			x = x.follow_up
	return null


func test_every_boss_has_one_or_two_cues_and_window_rules() -> void:
	assert_float(BossCounter.DATA.window).is_between(0.4, 0.6)
	var c := BossCounter.DATA.color
	assert_bool(c.r > 0.6 and c.g < 0.5 and c.b < 0.5).override_failure_message("빨강 아님").is_false()
	assert_bool(c.b >= c.r).override_failure_message("쇠빛 흰색 (금=기꺾만, 12-17)").is_true()
	var n := 0
	for f in DirAccess.get_files_at(DIR):
		var d := load(DIR + f) as EnemyData if f.ends_with(".tres") else null
		if d == null or not d.is_boss:
			continue
		n += 1
		var cues := 0  # 맨 위 공격과 그 이어치기 (와키자카는 3연 베기 셋째, 12-13)
		for a: EnemyAttackData in d.patterns:
			var x := a
			for i in 8:
				if x == null:
					break
				cues += int(x.counter_cue)
				x = x.follow_up
		assert_int(cues).override_failure_message(String(d.id)).is_between(1, 2)
	assert_int(n).is_equal(12)


func test_windup_opens_gold_window_once() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	var cue := _cue_attack(BOSS)
	b.attack.data = cue
	b.attack.state = EnemyAttack.State.READY
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	BossCounter.tick(b, sp)
	assert_bool(BossCounter.open_now(b)).is_true()
	assert_object(BossCounter.glow(b)).is_equal(BossCounter.DATA.body_glow)
	assert_int(int(b.get_meta(BossCounter.CUES, 0))).is_equal(1)
	BossCounter.tick(b, sp)
	assert_int(int(b.get_meta(BossCounter.CUES, 0))).is_equal(1)  # 같은 예고에 두 번 열지 않음
	b.set_meta(BossCounter.UNTIL, EnemyAttack.now_sec() - 0.01)
	assert_bool(BossCounter.open_now(b)).is_false()
	assert_object(BossCounter.glow(b)).is_equal(Color.WHITE)


func test_plain_attack_opens_nothing_and_non_counter_hit_does_nothing() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	for a: EnemyAttackData in BOSS.patterns:
		if not a.counter_cue and a.kind != EnemyAttackData.Kind.SHOOT:
			b.attack.data = a
			break
	b.attack.state = EnemyAttack.State.READY
	b.attack.begin_windup(b.global_position, player)
	BossCounter.tick(b, sp)
	assert_bool(BossCounter.open_now(b)).is_false()
	BossCounter.on_skill_hit(b, SkillDef.new(), player)  # 반격을 안 냈으면 아무 일 없음
	assert_int(int(b.get_meta(BossCounter.HITS, 0))).is_equal(0)


## 창 안에 반격을 내면 1초 안에 닿은 기술이 받아침 — 게이지가 크게 깎이고 한 번만.
func test_counter_cast_in_window_then_hit_breaks_gauge() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	BossCounter.on_counter_cast([b])  # 창이 닫혀 있으면 안 걸림
	BossCounter.on_skill_hit(b, null, player)
	assert_int(int(b.get_meta(BossCounter.HITS, 0))).is_equal(0)
	b.set_meta(BossCounter.UNTIL, EnemyAttack.now_sec() + 0.5)
	BossCounter.on_counter_cast([b])
	BossCounter.on_skill_hit(b, null, player)
	assert_int(int(b.get_meta(BossCounter.HITS, 0))).is_equal(1)
	assert_float(BossBreak.ratio(b)).is_less_equal(1.0 - BossCounter.DATA.chip_frac + 0.01)
	BossCounter.on_skill_hit(b, null, player)  # 한 번만
	assert_int(int(b.get_meta(BossCounter.HITS, 0))).is_equal(1)


func test_caster_opens_counter_without_evade() -> void:
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.kit = SkillKit.new()
	c.kit.counter = SkillDef.new()
	c.open_counter(0.5)
	assert_float(c.counter_time_left()).is_equal_approx(0.5, 0.001)


func test_counter_reels_again_only_after_min_interval() -> void:
	var now := [100.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.data = _cue_attack(BOSS)
	for step in [[0.0, true], [1.0, false], [BossCounter.DATA.min_interval, true]]:
		now[0] += float(step[0])
		b._stun_left = 0.0
		b.poise.gauge = 0.0
		b.attack.state = EnemyAttack.State.READY
		assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
		BossCounter.tick(b, sp)
		assert_bool(BossCounter.open_now(b)).is_true()  # 창은 늘 열린다
		BossCounter.on_counter_cast([b])
		BossCounter.on_skill_hit(b, null, player)
		assert_bool(b.is_stunned()).is_false()  # 끝까지 휘두름 (12-11): 예고 중엔 안 끊김
		b.attack._end_windup()
		b.attack.state = EnemyAttack.State.RECOVER  # 쳤다
		SwingThrough.tick(b)
		assert_bool(b.is_stunned()).is_equal(step[1])  # 휘청은 친 뒤, min_interval 뒤에만
		b.attack.cancel()
	assert_int(int(b.get_meta(BossCounter.HITS, 0))).is_equal(3)
