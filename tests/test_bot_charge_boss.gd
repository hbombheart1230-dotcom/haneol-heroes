extends GdUnitTestSuite
## 손 봇 4번 대장에게 (12-22 고침, BotHands.CHARGE_BOSS): 게임 판 봇(game_autopilot)은 BossSim.aim을 두지 않아
## SimCharge의 우두머리 규칙(_head)이 돌지 않았다 — 대장 칼끝 안에 붙어 있으면 4번을 안 썼다. 고친 손은 aim = 대장.
## 고정 상황: 순신이 정예 칼끝 안 (탭 거리 안)에 서 있고 4번이 준비됨.

const YI := "res://data/heroes/yi_sun_sin.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _scene() -> BossSim:
	var sim := BossSim.new(self)
	sim.use_hero(YI, 90.0, 170.0)
	return sim


func _place(sim: BossSim) -> void:
	sim.player.global_position = sim.boss.global_position + Vector2(0, 80)  # 칼끝 안, 탭 거리 안
	sim.charge._hold_left = -1.0


func test_charges_on_boss_when_aimed_and_safe() -> void:
	var sim := _scene()
	await sim.setup(ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, 11)
	_place(sim)
	var was := SimCharge.ENABLED
	SimCharge.ENABLED = true
	assert_bool(sim.caster.is_ready(SkillCaster.Slot.CHARGE)).is_true()
	assert_float(SimCharge.close_reach(sim.caster)).is_greater(80.0)
	sim.aim = null  # 예전 손: aim 없음 → 붙어 있으면 4번 안 씀
	assert_bool(sim.charge.tick(sim, [sim.boss], false, 1.0 / 60.0, false)).is_false()
	sim.aim = sim.boss  # 고친 손 (BotDecision: aim = 대장)
	assert_bool(sim.charge.tick(sim, [sim.boss], false, 1.0 / 60.0, true)).is_false()  # 위험(걷는 중·장판)이면 안 모음
	assert_bool(sim.charge.tick(sim, [sim.boss], false, 1.0 / 60.0, false)).is_true()  # 안전하면 다 모으기 시작
	assert_int(sim.charge.long_casts).is_equal(1)
	sim.charge.stop(sim)
	SimCharge.ENABLED = was
	sim.free_all()


func test_switch_default_on() -> void:
	assert_bool(BotHands.CHARGE_BOSS).is_equal(OS.get_environment("HH_BOT_CHARGE_BOSS") != "0")
