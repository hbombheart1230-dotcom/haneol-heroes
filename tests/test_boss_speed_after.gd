extends GdUnitTestSuite
## 광폭 뒤 빠르기 (12-22 사용자 "광폭 기존에 빨라지는 게 곱해지지 않게"): 대장마다 광폭 전/뒤 단계 9조합,
## 게임 길(spawn_boss → BossFrenzy.check → _swap, 외침 끝 BossFrenzyRoar.tick → on_frenzy_return)로 켠 실제 값의
## 공격 목록 합 (예고 + max(회복, 쿨))과 걷기가 '본디 × 맞추기 × 뒤 단계'와 ±2%. 뒤 = 보통이면 광폭 전 보통과 같다 (겹침 잡기).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const LEVELS := ["normal", "fast", "vfast"]
const TOL := 0.02

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 (시점 스위치는 속도와 무관)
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
	FrenzyRoll.override = null
	BossSpeed.set_override = null
	BossSim.reset_globals()


static func _level(id: String) -> BossSpeedData:
	return load("res://data/combat/boss_speed/%s.tres" % id) as BossSpeedData


func _pin(pre: String, post: String) -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = _level(pre)
	s.pick_after = _level(post)
	s.toggle_id = &""
	s.toggle_after = &""
	BossSpeed.set_override = s


func _bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for path in DirAccess.get_files_at("res://data/enemies"):
		if not path.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + path) as EnemyData
		if d and d.is_boss and d.boss_feel and d.boss_feel.frame and d.boss_feel.frenzy:
			out.append(BossModePick.apply(d))
	return out


static func _beat(list: Array) -> float:
	var s := 0.0
	for p in list:
		var a := p as EnemyAttackData
		while a:
			s += a.windup + maxf(a.recovery, a.follow_gap if a.follow_up else a.cooldown)
			a = a.follow_up
	return s


## 기대: 본디 × 맞추기 × 단계 (같은 계산 길이 아니라 단계를 바로 건 목록).
static func _want(d: EnemyData, level: String) -> EnemyData:
	return BossSpeed.with_speed(BossSpeed.with_speed(d, BossSpeed.tune_of(d), {}, false, true), _level(level), {}, true)


## 광폭 뒤 예고 바닥 (frenzy_tell_by_level, 12-28): 기대에도 같은 바닥 — 광폭 전 예고보다 늘지는 않는다. 바닥이 없으면 그대로.
static func _floored(post: Array, pre: Array) -> Array:
	for i in post.size():
		var a := post[i] as EnemyAttackData
		var b := pre[i] as EnemyAttackData
		while a and b:
			a.windup = maxf(a.windup, minf(b.windup, a.frenzy_tell(0)))
			a = a.follow_up
			b = b.follow_up
	return post


func _spawn(d: EnemyData) -> Enemy:
	sp.boss_data = BossSpeed.apply(d)
	sp.boss_spawned_once = false  # 조합마다 새 대장 (게임 길 그대로 spawn_boss)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.phase_invuln = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	return e


func test_nine_combos_follow_post_level_only() -> void:
	assert_bool(_bosses().size() >= 12).is_true()
	for d in _bosses():
		for pre in LEVELS:
			for post in LEVELS:
				_pin(pre, post)
				var e := _spawn(d)
				var tag := "%s pre %s post %s" % [d.id, pre, post]
				var before := _beat(e.attack.patterns)
				assert_float(before).override_failure_message(tag + " before").is_equal_approx(_beat(_want(d, pre).patterns), before * TOL)
				var walk0 := e.move_speed
				assert_bool(BossFrenzy.check(e, 0.01)).override_failure_message(tag + " check").is_true()
				assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
				var after := _beat(e.attack.patterns)
				var want := _beat(BossFrenzySkill.swapped(GiantForm.reach_list(e, _floored(_want(d, post).patterns, _want(d, pre).patterns)), e.data, 0))  # 거인 변신 (모용희: 예고 덧붙임·밟기)·바꿔 넣은 새 기술 (시마즈 십자 베기 12-23)은 빠르기가 아닌 광폭 변화라 기대에도 같이
				print("[speed-after] %-22s pre %-6s post %-6s beat %.2f -> %.2f (want %.2f)" % [d.id, pre, post, before, after, want])
				assert_float(after).override_failure_message("%s after %.2f want %.2f" % [tag, after, want]).is_equal_approx(want, want * TOL)
				if pre == post:
					var b0 := _beat(BossFrenzySkill.swapped(GiantForm.reach_list(e, _want(d, pre).patterns), e.data, 0))
					assert_float(after).override_failure_message(tag + " same level").is_equal_approx(b0, b0 * TOL)
				BossFrame.on_frenzy_return(e, d.boss_feel.frame)
				var k := _level(post).move_mult / _level(pre).move_mult
				var own := CommanderBasic.table().row(d.id)
				if own and own.frenzy_move > 0.0:  # 제 광폭 걷기가 있는 대장 (시마즈 12-22): 단계 걷기를 갈음한다, 곱하지 않음
					k = own.frenzy_move
				assert_float(e.move_speed / walk0).override_failure_message("%s walk x%.3f want x%.3f" % [tag, e.move_speed / walk0, k]).is_equal_approx(k, k * TOL)
				e.queue_free()


## 뒤 단계가 없는 묶음 (예전 길): 틀 frenzy_cooldown_mult·frenzy_speed_mult가 그대로 — 새 길과 둘이 겹치지 않는다.
func test_legacy_set_keeps_frame_path() -> void:
	BossSpeed.set_override = BossSpeedAfter.legacy_set()
	assert_bool(BossSpeedAfter.active()).is_false()
	_pin("normal", "vfast")
	assert_bool(BossSpeedAfter.active()).is_true()


## 틀 없는 우두머리 광폭 자료: 빠르기 곱만 1, 이어치기·피해는 그대로.
func test_speed_free_keeps_non_speed() -> void:
	var f := BossFrenzyData.new()
	f.cooldown_mult = 0.7
	f.recovery_mult = 0.75
	f.windup_mult = 0.8
	f.cooldown_mult_normal = 0.7
	f.chain_once = true
	f.damage_mult = 1.2
	var c := BossSpeedAfter.speed_free(f)
	assert_float(c.cooldown_mult).is_equal(1.0)
	assert_float(c.recovery_mult).is_equal(1.0)
	assert_float(c.windup_mult).is_equal(1.0)
	assert_float(c.cooldown_mult_normal).is_less(0.0)
	assert_bool(c.chain_once).is_true()
	assert_float(c.damage_mult).is_equal_approx(1.2, 0.0001)
	assert_float(f.cooldown_mult).is_equal_approx(0.7, 0.0001)  # 원본 그대로
