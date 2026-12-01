extends GdUnitTestSuite
## 0.5 우두머리 여덟 기술 (boss_skills.md 1~8장): 바탕 장치 + 뽑기 넷.
## 보통은 바탕 장치(고정), 어려움부터 묶음에서 뽑는다. 예고는 모두 0.65초 이상, 제어는 0.8초 이상.

const BOSSES := {
	"myeongnyang_kurushima": {
		"pool": "myeongnyang_pool",
		"base": "Ku_current",
		"base_tag": "lane",
		"skills": ["fire_arrow_rain", "anchor_snare", "hook_boats", "call_gunners"],
	},
	"noryang_shimazu": {
		"pool": "noryang_pool",
		"base": "Sh_mud",
		"base_tag": "field",
		"skills": ["powder_jars", "gunner_ring", "rope_drag", "tower_leap"],
	},
	"yodong_murongxi": {
		"pool": "yodong_pool",
		"base": "Yo_stones",
		"base_tag": "multi",
		"skills": ["iron_hook", "rider_charges", "frozen_stones", "ladder_shields"],
	},
	"silla_relief_chief": {
		"pool": "silla_relief_pool",
		"base": "Si_shields",
		"base_tag": "wall",
		"skills": ["arrow_rain", "gong_charges", "ford_mud", "vine_snare"],
	},
	"tsushima_pirate_chief": {
		"pool": "tsushima_pool",
		"base": "Ts_ambush",
		"base_tag": "summon",
		"skills": ["powder_jars", "chain_snare", "hook_pull", "boulder_roll"],
	},
	"four_garrisons_chief": {
		"pool": "four_garrisons_pool",
		"base": "Fg_whirl",
		"base_tag": "push",
		"skills": ["hounds", "log_roll", "snow_ground", "bow_volley"],
	},
	"chochungdo2_mantis": {
		"pool": "chochungdo2_pool",
		"base": "Ma_grab",
		"base_tag": "root",
		"skills": ["leaf_sweep", "wing_threat", "grass_pounces", "bug_swarm"],
	},
	"mukpodo_squirrel": {
		"pool": "mukpodo_pool",
		"base": "Sq_grapes",
		"base_tag": "multi",
		"skills": ["vine_drag", "squirrel_pack", "vine_pounces", "acorn_scatter"],
	},
}


func _boss(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _find(list: Array, id: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.resource_scene_unique_id == id:
			return a
	return null


## 보스 공격 모두 (바탕·단계·지옥 단계, 이어치기까지).
func _all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	for list in lists:
		for a in list:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_every_new_file_loads() -> void:
	for id: String in BOSSES:
		var b: Dictionary = BOSSES[id]
		assert_object(_boss(id)).override_failure_message(id).is_not_null()
		var stage: String = String(b["pool"]).trim_suffix("_pool")
		assert_object(load("res://data/enemies/draw/%s.tres" % b["pool"]) as BossDrawPool).is_not_null()
		for s: String in b["skills"]:
			var path := "res://data/enemies/draw/%s/%s.tres" % [stage, s]
			assert_object(load(path) as EnemyAttackData).override_failure_message(path).is_not_null()


func test_boss_references_its_pool_with_four_draw_skills() -> void:
	for id: String in BOSSES:
		var b: Dictionary = BOSSES[id]
		var d := _boss(id)
		var pool := d.boss_feel.draw_pool
		assert_str(pool.resource_path).is_equal("res://data/enemies/draw/%s.tres" % b["pool"])
		assert_int(pool.skills.size()).is_equal(4)
		var stage: String = String(b["pool"]).trim_suffix("_pool")
		var names := {}
		for s: EnemyAttackData in pool.skills:
			assert_str(s.resource_path.get_base_dir()).is_equal("res://data/enemies/draw/" + stage)
			assert_str(s.draw_name).override_failure_message(s.resource_path).is_not_empty()
			assert_bool(s.draw_tags.is_empty()).is_false()
			names[s.draw_name] = true
		assert_int(names.size()).is_equal(4)
		assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)  # 보통은 바탕 장치만
		assert_int(BossDraw.draws_for(pool, 1)).is_greater(0)


func test_base_mechanism_in_every_phase_and_tagged() -> void:
	for id: String in BOSSES:
		var b: Dictionary = BOSSES[id]
		var d := _boss(id)
		var base := _find(d.patterns, b["base"])
		assert_object(base).override_failure_message(id).is_not_null()
		assert_str(base.draw_name).is_empty()  # 바탕 장치는 뽑기 기술로 치지 않는다
		assert_bool(b["base_tag"] in base.draw_tags).is_true()
		var mid := (d.phases[0] as BossPhaseData).patterns
		assert_bool(_find(mid, b["base"]) != null or _find(mid, b["base"] + "_combo") != null).override_failure_message("%s 2단계 장치" % id).is_true()
		var late := _find((d.phases[1] as BossPhaseData).patterns, b["base"] + "_combo")
		assert_object(late).override_failure_message("%s 3단계 장치 뒤 따라치기" % id).is_not_null()
		assert_str(_shape(late.follow_up)).override_failure_message(id).is_not_equal(_shape(late))  # 장치 → 다른 꼴


## 맞는 꼴: 종류 + 여러 자리·세우기 (투석 원 둘 → 내려찍기는 같은 SLAM이라도 다른 꼴).
func _shape(a: EnemyAttackData) -> String:
	return "%d%s%s" % [int(a.kind), "m" if a.marks else "", "s" if a.spawn_on_strike else ""]


func test_windups_and_control_rules() -> void:
	for id: String in BOSSES:
		var d := _boss(id)
		var all := _all_attacks(d)
		all.append_array(d.boss_feel.draw_pool.skills)
		for a: EnemyAttackData in all:
			var msg := "%s %s%s" % [id, a.resource_path, a.resource_scene_unique_id]
			assert_float(a.windup).override_failure_message(msg).is_greater_equal(0.65)
			if a.pull_distance > 0.0 or a.push_distance > 0.0 or a.root_time > 0.0:
				assert_float(a.windup).override_failure_message(msg).is_greater_equal(0.8)
				assert_float(a.pull_distance).is_less_equal(260.0)
				assert_float(a.root_time).is_less_equal(1.0)


func test_pool_has_nothing_forbidden_with_base() -> void:
	for id: String in BOSSES:
		var d := _boss(id)
		var pool := d.boss_feel.draw_pool
		var base := BossDraw.base_attacks(d)
		for s: EnemyAttackData in pool.skills:
			assert_bool(BossDraw.allowed(pool, [], s, base)).override_failure_message("%s %s" % [id, s.draw_name]).is_true()
		for n in range(20):  # 지옥 뽑기는 늘 둘 이상, 제어는 하나까지
			var picks := BossDraw.pick(pool, 4, n, base)
			assert_int(picks.size()).is_greater_equal(2)
			var controls := picks.filter(func(c: EnemyAttackData) -> bool: return "control" in c.draw_tags).size()
			assert_int(controls).is_less_equal(1)


func test_patches_avoid_seal_red_and_orange() -> void:
	for id: String in BOSSES:
		var d := _boss(id)
		var all := _all_attacks(d)
		all.append_array(d.boss_feel.draw_pool.skills)
		for a: EnemyAttackData in all:
			if a.patch:
				var c := a.patch.color
				assert_bool(c.r > c.g + 0.15 and c.r > c.b + 0.15).override_failure_message(id).is_false()
