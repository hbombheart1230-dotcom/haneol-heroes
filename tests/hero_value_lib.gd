extends RefCounted
## 넓게 패 끝까지 헛패 없음 재기 (패 v4, HH_BAL_PART=wide, 난이도 HH_BAL_MODE): 기술마다 [넓게 패, 많이 패, 큰 변형] —
## 넓게 k장 × 많이 m장 (넓게 3 + 많이 3 이면 큰 변형 1장 더 = 7장째) → 닿는 끝. 줄: [bal-wide].

const Lib := preload("res://tests/hero_balance_lib.gd")

const WIDE := {"yi_sun_sin": [[SkillCaster.Slot.TAP, "haeryong_wide", "haeryong_deep", "major_whirl"], [SkillCaster.Slot.DASH, "pado_long", "pado_more", "major_trail"],
	[SkillCaster.Slot.CHARGE, "haeil_big", "haeil_more", "major_lance"], [SkillCaster.Slot.COUNTER, "counter_power", "counter_more", "major_follow"]]}


static func wide(suite: Node, id: String) -> void:
	var mode := int(OS.get_environment("HH_BAL_MODE")) if OS.get_environment("HH_BAL_MODE") != "" else 0
	for e: Array in WIDE[id]:
		for k in 4:
			for m in 4:
				var cards := {}
				if k > 0:
					cards[e[1]] = k
				if m > 0:
					cards[e[2]] = m
				if k == 3 and m == 3:
					cards[e[3]] = 1
				var r: Array = await Lib.reach_one(suite, id, {"level": 1, "vfx": -1, "cap": true, "mode": mode, "cards": cards}, e[0])
				print("[bal-wide] hero=%s slot=%d mode=%d wide=%d many=%d major=%d far=%.0f line_hits=%d crowd_hits=%d" % [id, int(Lib.Rig.SLOT_NUM[e[0]]), mode, k, m, 1 if cards.has(e[3]) else 0, float(r[0]), int(r[1]), int(r[2])])
