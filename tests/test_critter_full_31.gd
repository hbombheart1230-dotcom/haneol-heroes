extends GdUnitTestSuite
## 풀벌레 나비 수와 피해 (31): 진짜 연타 · 털기 속에서 잰다. [critter-full] 줄에 수를 남긴다.

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 30.0
const HANDS := {
	"0장": {},
	"많이1": {&"critter_long": 1},
	"많이3": {&"critter_long": 3},
	"넓게3": {&"critter_more": 3},
	"완성": {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1},
}


func _fight(ground: String, cards: Dictionary, plum: bool, run_seed: int, reach: float) -> Dictionary:
	await get_tree().physics_frame
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	seed(run_seed)
	FightRng.seed_run(run_seed)
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.all_skills = plum
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int(cards.get(u.id, 0)):
			b.apply(u)
	var tap := b.hero.kit.tap as CritterSkill
	if reach > 0.0:
		tap.set("full_reach", reach)
	if ground != "대장":
		for i in 10 if ground == "떼" else 5:
			rig.list.append(rig.enemy(_tough("waegun_soldier"), Vector2.from_angle(TAU * i / 5.0 + 0.3) * (120.0 + 70.0 * (i / 5))))
	if ground != "떼":
		rig.list.append(rig.enemy(_tough("waegun_commander"), Vector2(0, -120)))
	var got := {"most": 0, "sum": 0, "n": 0}
	rig.run(SECS, func() -> void:
		var n := get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()
		got["most"] = maxi(got["most"], n)
		got["sum"] += n
		got["n"] += 1)
	var dmg := 0
	for k: String in rig.tally:
		dmg += int(rig.tally[k]) if k.begins_with("1번") or k.begins_with("3번") else 0
	rig.teardown()
	return {"dmg": dmg, "most": got["most"], "mean": float(got["sum"]) / got["n"]}


func _tough(id: String) -> EnemyData:
	var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	return d


func test_probe() -> void:
	var has := "little_reach" in CritterSkill.new()
	for reach: float in ([1.5, 2.0, 2.6] if has else [0.0]):
		for ground: String in ["떼", "섞임", "대장"]:
			if ground == "대장" and reach > 1.5 and reach < 2.5:
				continue
			for plum: bool in [false, true]:
				for hand: String in ["완성"] if reach > 1.5 else ["많이1", "많이3", "완성"]:
					var dmg := 0
					var most := 0
					var mean := 0.0
					for s in [5, 6, 7]:
						var r: Dictionary = await _fight(ground, HANDS[hand], plum, s, reach)
						dmg += int(r["dmg"])
						most = maxi(most, r["most"])
						mean += r["mean"] / 3.0
					print("[critter-full] %.1f|%s|%s|%s|%d|%d|%.1f" % [reach, ground, "매화" if plum else "벌레만", hand, dmg / 3, most, mean])
