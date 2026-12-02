class_name SweepCfg
extends RefCounted
## 탐침 (probe/manchuria-normal만, 합치지 않음 — 메인 2026-12-02 "지옥 만주가 보통보다 쉽다 = 지옥이 안 붙나?"):
## 판을 꾸린 직후(run_full 전) 이 판에 실제로 걸린 난이도 설정을 한 줄로. 프로세스마다 한 번.

static var _done := false


static func report(sim: RunSim, stage: String) -> void:
	if _done:
		return
	_done = true
	var sp := sim.spawner
	var orig := sim.stage.boss if sim.stage else null
	var b := sp.boss_data
	var traits: PackedStringArray = []
	var seen := {}
	for w: WaveData in sim.stage.waves.waves:
		var list: Array = w.enemies.duplicate()
		list.append_array(w.elite_group)
		for e: EnemyData in list:
			if e and not seen.has(e.id):
				seen[e.id] = true
				for t in e.active_traits(sp.difficulty_level, 99, sp.difficulty_mode):
					traits.append("%s:%s" % [e.id, t.id])
	var ts := load("res://data/ui/tell_show.tres") as TellShowData
	var cam := sim.player.get_node_or_null("Camera2D") as Camera2D
	print("[sweep-view] %s: viewport %s, camera %s, world %s" % [stage, str(sim.player.get_viewport_rect().size), str(cam != null),
		str(sim.player.get_viewport_rect().size / cam.zoom) if cam else "-"])
	print("[sweep-cfg] %s level %d hero %s: smarts %d, spawner mode %d level %d, mid traits %d, boss patterns %d→%d phases %d→%d, follow %s, tell mode %d, traits %s" % [
		stage, sim.level, sim.player.hero.id, sim.smarts(), sp.difficulty_mode, sp.difficulty_level,
		sp.mid_traits.count if sp.mid_traits else 0,
		orig.patterns.size() if orig else -1, b.patterns.size() if b else -1,
		orig.phases.size() if orig else -1, b.phases.size() if b else -1,
		str(b.boss_feel.smarts_follow != null and sim.smarts() >= b.boss_feel.smarts_follow_from) if b and b.boss_feel else "-",
		ts.mode_by_level[clampi(sp.difficulty_mode, 0, ts.mode_by_level.size() - 1)] if ts and not ts.mode_by_level.is_empty() else -1,
		str(traits)])
