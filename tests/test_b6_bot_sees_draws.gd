extends GdUnitTestSuite
## B6 준비 (build/plan/b6_plan.md 2절 2번): 어려움·지옥 뽑기 기술 16개마다 시뮬 피하는 봇(SimDodge)이 예고를 "보는지".
## 봇은 적의 EnemyAttack만 본다: 쏘기면 겨눈 줄 위인지, 아니면 attack.contains(영웅 자리). 함께 터지는 표시(BossMark)·
## 세운 벽·장판은 보지 않는다. 안 보이는 기술은 봇이 억울하게 맞으므로, 측정 전에 봇을 고칠 목록이다.
## 보고만 ([bot-sees] 줄), 단언 없음 — 목록을 보고 봇을 고친다.

const POOLS := {
	"hansan": ["res://data/enemies/waegun_commander.tres", ["bamboo_wall", "chain_snare", "fire_ship", "powder_jars"]],
	"manchuria": ["res://data/enemies/boss_general.tres", ["arrow_rain", "hoof_dust", "push_spin", "ring_riders"]],
	"gyeongbok": ["res://data/enemies/jurchen_chieftain.tres", ["hook_spear", "ice_ground", "palisade", "rider_charges"]],
	"chochungdo": ["res://data/enemies/cc_frog.tres", ["leaf_pounce", "tadpoles", "vine_fence", "vine_grab"]],
}
const GAPS := [140.0, 260.0]


func after_test() -> void:
	BossSim.reset_globals()


## 봇이 이 예고를 보는지 (SimDodge.dodge와 같은 조건, 시간 조건만 뺌).
static func bot_sees(a: EnemyAttack, p: Vector2) -> bool:
	if a == null or a.state != EnemyAttack.State.WINDUP:
		return false
	if a.is_shoot():
		var off := p - a.aim_origin
		return absf(off.dot(a.aim_dir.orthogonal())) < 50.0 and off.dot(a.aim_dir) > 0.0
	return a.contains(p)


func test_report_which_draw_skills_the_bot_sees() -> void:
	var blind := PackedStringArray()
	for stage in POOLS:
		var row: Array = POOLS[stage]
		for skill: String in row[1]:
			var path := "res://data/enemies/draw/%s/%s.tres" % [stage, skill]
			var seen := PackedStringArray()
			for gap: float in GAPS:
				var r := DrawRig.make(self, row[0], path, gap)
				var e: Enemy = r[0]
				var p: Player = r[1]
				var sp: EnemySpawner = r[2]
				e.attack.begin_windup(e.global_position, p)
				var marks := BossMark.spawn(e)
				var d := e.attack.data
				var sees := bot_sees(e.attack, p.global_position)
				seen.append("%d:%s" % [gap, "yes" if sees else "NO"])
				print("[bot-sees] %s %s gap %d: kind %d, sees %s, marks %d, root %.1f, pull %.0f, push %.0f, spawn %s, patch %s" % [
					stage, skill, gap, d.kind, sees, marks.size(), d.root_time, d.pull_distance, d.push_distance,
					"yes" if d.get("spawn_on_strike") else "no", "yes" if d.get("patch") else "no"])
				e.attack.cancel()
				for c in sp.get_children():
					c.free()
			if not "yes" in "".join(seen):
				blind.append("%s/%s" % [stage, skill])
	print("[bot-sees] blind (봇이 어느 거리에서도 못 봄): %s" % ", ".join(blind))
	assert_bool(true).is_true()
