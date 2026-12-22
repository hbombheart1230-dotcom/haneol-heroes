extends GdUnitTestSuite
## 손 틀 ↔ 실제 판 견주기, 손 틀 쪽 (12-22 메인 조건: 우두머리 표를 쓰기 전에 손 틀이 실제 판과 ±5% 안인지).
## 영웅마다 자기 첫 전장의 대장 바로 표 줄(보통)로 자란 영웅 + 큰 허수아비 하나, 30초, 씨앗 11·23·37.
## 출처는 두 판 같은 셈 (tests/hero_dps_spy.gd). 실제 판 쪽은 tools/sim/hero_dps_scene.gd ([xcheck-scene]).
## 결과는 로그 [xcheck-rig] (보고용 — 값 확인 없음, 피해 > 0만).

const Rig := preload("res://tests/hero_dps_rig.gd")
const Spy := preload("res://tests/hero_dps_spy.gd")
const TIME := 30.0
const SEEDS := [11, 23, 37]
## 영웅 → 자기 첫 전장 (실제 판 쪽과 같게).
const FIRST := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433", "shin_saimdang": "chochungdo"}


func after_test() -> void:
	BossSim.reset_globals()


func _one(id: String, s: int) -> int:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var hero := ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var row: Dictionary = BossRush.table().row(StringName(id), StringName(FIRST[id]))
	var rig = Rig.new(self)
	rig.setup(hero, row)
	FightRng.seed_run(s)
	VfxRng.seed_for_test(s)
	var spy = Spy.new()
	spy.install(rig.caster)
	var d: Enemy = rig.dummy()
	spy.watch(d)
	rig.run(TIME)
	var dealt: int = d.health.max - d.health.current
	print("[xcheck-rig] hero=%s stage=%s seed=%d total=%d spy=%d level=%d picked=%d atk=%d hp=%d | %s" % [id, FIRST[id], s, dealt, spy.total(),
		int(row.get("level", 0)), rig.build.picked.size() if rig.build else -1, int(rig.atk.data.melee_damage) if rig.atk.data else -1,
		rig.p.health.max, spy.shares()])
	spy.uninstall()
	rig.teardown()
	return dealt


func test_rig_side_of_scene_crosscheck(timeout := 900000) -> void:
	for id: String in FIRST:
		var sum := 0
		for s: int in SEEDS:
			var dealt: int = await _one(id, s)
			assert_int(dealt).is_greater(0)
			sum += dealt
		print("[xcheck-rig-mean] hero=%s total=%.0f" % [id, float(sum) / SEEDS.size()])
