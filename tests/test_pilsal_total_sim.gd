extends GdUnitTestSuite
## 대장 필살 '다 맞으면' 몫 (사용자 12-14 "대장 필살기는 맞으면 10% 피 남을 수준으로") — 보고용 시뮬 (tests/boss_sim.gd, 결정적).
## '다 맞으면' 합 자체는 비시뮬 test_pilsal_total이 본다.
##  test_pilsal_pair: 피하는 봇(예고 놓침 HH_PS_MISS, 기본 서툰 0.2)으로 바꾸기 전(old: 아래 OLD 값을 메모리에서 되돌림)·뒤(new: 데이터)
##    같은 씨앗 짝. [pilsal-pair] 줄: 이김·받은 피해·필살 피해·필살로 죽음. 성장은 GrownHeroes (그 전장 물결).
## env: HH_PS_SEEDS (기본 12, 씨앗 11+12i), HH_PS_HERO (영웅 하나만), HH_PS_MISS.

const BAL := preload("res://tests/test_boss_balance_sim.gd")
## 전장, 우두머리, 주인 영웅, 바꾸기 전 pilsal_hit_frac (b37bcbdf, 와키자카는 아주 빠름 틀).
const CASES := [
	["hansan_1592", "waegun_commander", "yi_sun_sin", 0.35],
	["myeongnyang_1597", "myeongnyang_kurushima", "yi_sun_sin", 0.26],
	["noryang_1598", "noryang_shimazu", "yi_sun_sin", 0.35],
	["manchuria_395", "boss_general", "gwanggaeto", 0.35],
	["yodong_402", "yodong_murongxi", "gwanggaeto", 0.35],
	["silla_relief_400", "silla_relief_chief", "gwanggaeto", 0.35],
	["gyeongbokgung_1433", "jurchen_chieftain", "sejong", 0.35],
	["tsushima_1419", "tsushima_pirate_chief", "sejong", 0.35],
	["four_garrisons_1443", "four_garrisons_chief", "sejong", 0.35],
	["chochungdo", "cc_frog", "shin_saimdang", 0.35],
	["chochungdo2_garden", "chochungdo2_mantis", "shin_saimdang", 0.35],
	["mukpodo_garden", "mukpodo_squirrel", "shin_saimdang", 0.35],
]
## 와키자카 틀은 BossModePick이 캐시에서 꺼낸다 → old면 그 캐시 사본을 잠깐 되돌린다.
const WAKI_FRAMES := ["res://data/combat/boss_frame_vfast.tres", "res://data/combat/boss_frame_fast.tres"]


## 필살 동안 기록 (BossSim._tick_extra에 끼움): 큰 박자 RUN(외침·체크부터 사슬 끝까지) 동안 받은 피해·쓰러짐.
## 그 사이 부하·닿기 피해도 함께 센다 (필살 중 받은 피해).
class Probe extends BossSim:
	var running := false
	var beats := 0
	var died_in := false
	var pilsal_dmg := 0

	func hook() -> void:
		player.hurt.connect(_on_hurt)

	func _on_hurt(amount: int) -> void:
		if running:
			pilsal_dmg += amount

	func _tick_extra(_res: Dictionary) -> void:
		var b := BossBigBeat.of(boss) if is_instance_valid(boss) else null
		var run_now := b != null and b.state == BossBigBeat.State.RUN
		if run_now and not running:
			beats += 1
		running = run_now
		if running and player.is_dead():
			died_in = true


func after_test() -> void:
	BossSim.reset_globals()


func _env_int(key: String, dflt: int) -> int:
	var v := OS.get_environment(key)
	return int(v) if v.is_valid_int() else dflt


func _cases() -> Array:
	var only := OS.get_environment("HH_PS_HERO")
	return CASES.filter(func(c: Array) -> bool: return only == "" or c[2] == only)


## old면 바꾸기 전 값으로 (되돌릴 목록을 돌려줌). d는 IGNORE_DEEP 사본이라 그 틀만 바뀐다.
func _variant(d: EnemyData, c: Array, old: bool) -> Array:
	var undo := []
	if not old:
		return undo
	if c[1] == "waegun_commander":
		for p in WAKI_FRAMES:
			var f := load(p) as BossFrameData
			undo.append([f, f.pilsal_hit_frac])
			f.pilsal_hit_frac = c[3]
	if d.boss_feel and d.boss_feel.frame:
		d.boss_feel.frame.pilsal_hit_frac = c[3]
	return undo


func _restore(undo: Array) -> void:
	for u in undo:
		(u[0] as BossFrameData).pilsal_hit_frac = u[1]


func _fight(c: Array, s: int, old: bool, miss: float) -> Dictionary:
	var hc: Array = BAL.HEROES[c[2]]
	var sim := Probe.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % c[2], hc[0], hc[1])
	var grown: Array = await GrownHeroes.take(self, c[2], s, GrownHeroes.At.BOSS, c[0])
	var hero: HeroData = grown[0]
	sim.hero_override = hero
	sim.start_hp_ratio = grown[2]
	sim.on_stage(c[0], hero)
	var d := BAL.boss_for("res://data/enemies/%s.tres" % c[1], hero, sim.map_step)
	var undo := _variant(d, c, old)
	await sim.setup(d, s)
	sim.hook()
	sim.miss_rate = miss
	var r := sim.run(BossSim.Bot.DODGE, 200.0)
	r["beats"] = sim.beats
	r["died_in"] = sim.died_in
	r["pilsal_dmg"] = sim.pilsal_dmg
	_restore(undo)
	sim.free_all()
	return r


func test_pilsal_pair() -> void:
	var n := _env_int("HH_PS_SEEDS", 12)
	var mv := OS.get_environment("HH_PS_MISS")
	var miss := float(mv) if mv.is_valid_float() else BossSim.SLOPPY_MISS
	for c: Array in _cases():
		var tally := {}
		for v in ["old", "new"]:
			tally[v] = {"win": 0, "dmg": 0, "pdmg": 0, "pdeath": 0, "lose": 0, "time": 0.0}
		for i in n:
			var s := 11 + 12 * i
			for v in ["old", "new"]:
				var r: Dictionary = await _fight(c, s, v == "old", miss)
				var t: Dictionary = tally[v]
				t["win"] += int(r["won"])
				t["lose"] += int(r["lost"])
				t["dmg"] += int(r["damage"])
				t["pdmg"] += int(r["pilsal_dmg"])
				t["pdeath"] += int(r["died_in"])
				t["time"] += float(r["time"])
				print("[pilsal-seed] %-22s %s seed %d %s t %.1f dmg %d pilsal %d died_in %s beats %d" % [c[1], v, s,
					"WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], r["damage"], r["pilsal_dmg"], r["died_in"], r["beats"]])
		for v in ["old", "new"]:
			var t: Dictionary = tally[v]
			print("[pilsal-pair] %-22s %-13s %s win %d/%d lose %d dmg/fight %.0f pilsal dmg/fight %.0f pilsal deaths %d time %.0f" % [c[1], c[2], v,
				t["win"], n, t["lose"], float(t["dmg"]) / n, float(t["pdmg"]) / n, t["pdeath"], float(t["time"]) / n])
