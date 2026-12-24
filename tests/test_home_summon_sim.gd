extends GdUnitTestSuite
## 함께 싸우기 부르기 한 번이 우두머리 체력의 얼마를 깎는지 — 보고만 ([summon-sim], 막는 띠 없음).
## 피해를 맞추지 않는다: 불려 온 영웅은 직접 고른 영웅 그대로 (사용자 12-24, test_ally_same_hits가 지킴). 대장 체력이나 영웅이 바뀌면 이 수도 바뀐다.
## 게임에서 부르는 그대로: AllyHero가 ally_time초 동안 걸어가 치고, 나타나며 기술 한 번. 원정 열두 조합 (고른 영웅 넷 × 남의 전장 셋) × 보통·지옥.
## 우두머리 체력은 고른 영웅 배율(BossHpScale)과 난이도를 곱한 값, 우두머리는 영웅 앞 BOSS_AT에 서 있다. 실제 물리 틀로 굴린다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const STAGES := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433",
	"shin_saimdang": "chochungdo"}
const BOSS_AT := Vector2(0, -150)
## 물러간 뒤 남은 효과(벌레·별·장판)까지.
const TAIL := 2.0
const NAMES := {0: "보통", 2: "지옥"}


func after_test() -> void:
	BossSim.reset_globals()


func _hero(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


## 깎은 몫. skill_only면 평타 없이 기술 한 번만.
func _call(player_id: String, home_id: String, level: int, skill_only: bool) -> float:
	var heroes: Array = HEROES.map(func(x: String) -> HeroData: return _hero(x))
	var me: HeroData = heroes[HEROES.find(player_id)]
	var stage := ResourceLoader.load("res://data/stages/%s.tres" % STAGES[home_id], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var curve := ResourceLoader.load("res://data/difficulty/curve.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as DifficultyCurve
	var sim := BossSim.new(self)
	sim.hero_override = me
	sim.level = level
	await sim.setup(curve.scaled(BossHpScale.for_hero(stage.boss, me), level), 7, BOSS_AT)
	sim.player.grant_invulnerability(1000.0)
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(heroes, me, StringName(STAGES[home_id]))).is_true()
	var ally := AllyHero.spawn_into(self, sim.player, rules)
	assert_object(ally).is_not_null()
	if skill_only:
		ally.attack.set_physics_process(false)
		ally._tap_t = INF
	var hp := sim.boss.health
	var share := 0.0
	var t := 0.0
	while t < rules.data.ally_time + TAIL and is_instance_valid(sim.boss) and not hp.is_dead():
		await get_tree().physics_frame
		t += BossSim.DT
		sim._t += BossSim.DT
		Engine.time_scale = 1.0
		share = float(hp.max - hp.current) / float(hp.max)
	if is_instance_valid(ally):
		if is_instance_valid(ally.body):
			ally.body.free()
		ally.free()
	sim.free_all()
	return share


func _report(level: int) -> void:
	for home: String in HEROES:
		var all: Array[float] = []
		var skill := 0.0
		for me: String in HEROES:
			if home == me:
				continue
			var s := await _call(me, home, level, false)
			all.append(s)
			if skill == 0.0:
				skill = await _call(me, home, level, true)
			print("[summon-sim] %s %s가 부른 %s: 우두머리 체력의 %.1f%%" % [NAMES[level], me, home, s * 100.0])
		assert_float(all.min()).override_failure_message("%s 부르기가 아무것도 안 깎음" % home).is_greater(0.0)
		print("[summon-sim] %s 평균 %s: 10초 전체 %.1f%%, 기술만 %.1f%%" % [NAMES[level], home, all.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / all.size() * 100.0, skill * 100.0])


func test_report_normal() -> void:
	await _report(0)


func test_report_hell() -> void:
	await _report(2)
