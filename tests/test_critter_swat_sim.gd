extends GdUnitTestSuite
## 우두머리가 풀벌레를 쳐 없앰 (CritterSwat, 사용자 2026-12-01 시험판 9) 전·후: 사임당 대 우두머리 넷 (BossSim, 피하는 봇, 씨앗 셋).
## 성장 없이 풀벌레 패 다 모음(화접도 포함)과 기본, 한 방·털기 끔(전) / 데이터 값(후). 보고만: [critter-swat] 줄 —
## 우두머리 잡는 시간 평균, 이김 수, 지운 풀벌레 수.

const BOSSES := {
	"hansan": "res://data/enemies/waegun_commander.tres",
	"manchuria": "res://data/enemies/boss_general.tres",
	"gyeongbok": "res://data/enemies/jurchen_chieftain.tres",
	"chochung": "res://data/enemies/cc_frog.tres",
}
const HERO := "res://data/heroes/shin_saimdang.tres"
const SEEDS := [11, 23, 37]
const ALL := ["critter_more", "critter_more", "critter_long", "critter_long", "critter_dmg", "critter_dmg", "critter_dmg",
	"critter_quick", "critter_quick", "major_butterflies"]


func after_test() -> void:
	BossSim.reset_globals()


static func _hero(ids: Array, swat: int) -> HeroData:
	var b := RunBuild.new()
	var src := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	b.hero = src.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for id in ids:
		for pool in [b.hero.upgrade_pool, b.hero.major_pool]:
			if pool == null:
				continue
			for u in pool.upgrades:
				if u.id == StringName(id):
					b.apply(u)
	if swat == 0:  # 전: 한 방·털기 모두 끔
		(b.hero.kit.tap as CritterSkill).boss_swat_max = 0
		(b.hero.kit.tap as CritterSkill).boss_shake_max = 0
	return b.hero


func _fight(boss: String, ids: Array, swat: int) -> Array:
	var t := 0.0
	var wins := 0
	var swatted := 0
	for s in SEEDS:
		var sim := BossSim.new(self)
		sim.use_hero(HERO, 150.0, 240.0)
		sim.hero_override = _hero(ids, swat)
		var d := ResourceLoader.load(BOSSES[boss], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
		await sim.setup(BossHpScale.for_hero(d, sim.hero_override), s)
		CritterSwat.total = 0
		var r := sim.run(BossSim.Bot.DODGE, 200.0)
		swatted += CritterSwat.total
		sim.free_all()
		t += float(r["time"])
		wins += 1 if r["won"] else 0
	return [t / SEEDS.size(), wins, swatted]


func test_report(timeout := 1800000) -> void:
	var data_swat := (load(HERO) as HeroData).kit.tap.get("boss_swat_max") as int
	for boss in BOSSES:
		for build in [["base", []], ["all+hwa", ALL]]:
			var before := await _fight(boss, build[1], 0)
			var after := await _fight(boss, build[1], data_swat)
			print("[critter-swat] %s %s: boss time %.1fs → %.1fs, wins %d → %d /%d, swatted %d (max %d per hit)" % [boss, build[0],
				before[0], after[0], before[1], after[1], SEEDS.size(), after[2], data_swat])
	assert_bool(true).is_true()
