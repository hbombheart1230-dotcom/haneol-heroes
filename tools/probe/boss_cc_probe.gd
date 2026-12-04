extends SceneTree
## 탐침 (읽기만, 2026-12-01 무력화 업계 기준 재기, HH_PROBE_GROWN=1 = 성장 영웅): how much each hero halts a boss (freeze / stun / poise stagger) and how many windups complete.

const BOSSES := {
	"hansan": "res://data/enemies/waegun_commander.tres",
	"manchuria": "res://data/enemies/boss_general.tres",
	"gyeongbok": "res://data/enemies/jurchen_chieftain.tres",
	"chochung": "res://data/enemies/cc_frog.tres",
}
const HEROES := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0], "shin_saimdang": [150.0, 240.0]}


class Probe extends BossSim:
	var m := {}
	var _was_frozen := false
	var _was_stun := false
	var _wu_halt := 0.0
	var _prev_state := EnemyAttack.State.READY

	func _tick_extra(_res: Dictionary) -> void:
		if not is_instance_valid(boss):
			return
		var fr := boss.is_frozen()
		var stn := boss.is_stunned()
		var st := boss.attack.state if boss.attack else EnemyAttack.State.READY
		m["frozen_t"] = float(m.get("frozen_t", 0.0)) + (DT if fr else 0.0)
		m["stun_t"] = float(m.get("stun_t", 0.0)) + (DT if stn and not fr else 0.0)
		if fr and not _was_frozen:
			m["freezes"] = int(m.get("freezes", 0)) + 1
		if stn and not _was_stun:
			m["stuns"] = int(m.get("stuns", 0)) + 1
		if st == EnemyAttack.State.WINDUP and (fr or stn):
			m["wu_halt_t"] = float(m.get("wu_halt_t", 0.0)) + DT
		_was_frozen = fr
		_was_stun = stn
		_prev_state = st


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var suite := Node.new()
	root.add_child(suite)
	var grown_mode := OS.get_environment("HH_PROBE_GROWN") == "1"
	var seeds := [11] if grown_mode else [11, 23]
	for b in BOSSES:
		for h in HEROES:
			for s in seeds:
				var c: Array = HEROES[h]
				var sim := Probe.new(suite)
				sim.use_hero("res://data/heroes/%s.tres" % h, c[0], c[1])
				if grown_mode:
					var g: Array = await GrownHeroes.take(suite, h, s, GrownHeroes.At.BOSS)
					sim.hero_override = g[0]
				var d := ResourceLoader.load(BOSSES[b], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
				if grown_mode:
					d = BossHpScale.for_hero(d, sim.hero_override)
				await sim.setup(d, s)
				var r := sim.run(BossSim.Bot.DODGE, 120.0)
				var t: float = maxf(r["time"], 0.01)
				var stag := sim.boss.poise.staggers if is_instance_valid(sim.boss) and sim.boss.poise else -1
				var wu: int = r["windups"].size()
				var sk: int = r["strikes"].size()
				print("[probe] %s %s s%d %s t=%.0fs won=%s | windups %d strikes %d done=%.0f%% | freezes/min %.0f frozen %.0f%% | stuns/min %.1f stun %.0f%% | poise staggers %d | halt-during-windup %.2fs/windup" % [
					b, h, s, "grown" if grown_mode else "base", t, r["won"], wu, sk, 100.0 * sk / maxf(wu, 1),
					float(sim.m.get("freezes", 0)) / t * 60.0, float(sim.m.get("frozen_t", 0.0)) / t * 100.0,
					float(sim.m.get("stuns", 0)) / t * 60.0, float(sim.m.get("stun_t", 0.0)) / t * 100.0, stag,
					float(sim.m.get("wu_halt_t", 0.0)) / maxf(wu, 1)])
				sim.free_all()
	BossSim.reset_globals()  # sim.setup이 건 정적 시계 람다를 풀고 끝낸다 (double free, 134)
	quit(0)
