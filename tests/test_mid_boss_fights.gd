extends GdUnitTestSuite
## 중간 우두머리 싸움 시뮬레이션 (sim 층, test_mid_boss.gd에서 나눔 — 400줄): 무대 주인 영웅이 피하며 쳐서 혼자 싸우는 중간 우두머리를
## 15~25초 안에, 무리 셋(한산 돌격·조총·북잡이 등)을 15~120초 안에 막힘 없이 잡는지. 데이터·물결·연출 규칙은 test_mid_boss.gd.

## 네 무대 중간 보스 → 무대 주인 영웅, 붙는 거리, 탭 거리 (StageSim.HEROES와 같은 값).
const MIDS := {
	"res://data/enemies/waegun_elite.tres": ["yi_sun_sin", 90.0, 170.0],
	"res://data/enemies/elite_warrior.tres": ["gwanggaeto", 110.0, 200.0],
	"res://data/enemies/jurchen_elite.tres": ["sejong", 280.0, 520.0],
	"res://data/enemies/cc_mantis.tres": ["shin_saimdang", 150.0, 240.0],
}


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


## 결정적 시뮬레이션: 무대 주인 영웅이 피하며 치면 (영웅 배율 받은 체력) 15~25초 안에 잡고 (등장 대기·소환 포함),
## 막힘 없이, 같은 공격 연속 없이. 보통 실행은 씨앗 하나, HH_SLOW=1이면 셋.
## 셋 무리를 이끄는 우두머리 (지금 넷 다)도 혼자 싸움으로 잰다: 이기고, 막힘·묶임 없이, 같은 공격 연속 없이. 체력은 셋 싸움 기준이라
## 길이(혼자 29~60초+, 2026-12-03)는 기록만 — 셋 길이는 test_hansan_trio_fight. 예전엔 무리 안이면 건너뛰어 아무것도 안 쟀다.
func test_mid_boss_fight_length() -> void:
	var seeds := [11, 23, 37] if OS.get_environment("HH_SLOW") == "1" else [11]
	var grouped: Array = []  # 무리로 싸우는 중간 우두머리 (한산 셋)는 따로 test_hansan_trio_fight
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		for w: WaveData in (load("res://data/stages/%s.tres" % id) as StageTheme).waves.waves:
			for e: EnemyData in w.elite_group:
				grouped.append(e.resource_path)
	for path in MIDS:
		var lead := grouped.has(path)  # 셋 무리를 이끄는 우두머리: 길이 띠 없이 리듬·이김만
		var c: Array = MIDS[path]
		var hp := "res://data/heroes/%s.tres" % c[0]
		var total := 0.0
		for s in seeds:
			var grown: Array = await GrownHeroes.take(self, c[0], s, GrownHeroes.At.MID)  # 중장 물결까지 성장한 영웅
			var sim := BossSim.new(self)
			sim.use_hero(hp, c[1], c[2])
			sim.hero_override = grown[0]
			sim.start_hp_ratio = grown[2]  # 물결에서 깎인 채 (게임처럼, 시뮬 맞추기 #6)
			var hero: HeroData = grown[0]
			var d := ChaseSwitch.patch(ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData)  # 보고용 전·후
			await sim.setup(BossHpScale.for_hero(d, hero), s)
			var r := sim.run(BossSim.Bot.DODGE, LEAD_LIMIT if lead else 60.0)
			print(BossSim.line("mid-boss %s %s (level %d) seed %d%s" % [d.id, c[0], grown[1], s, " lead-alone" if lead else ""], r))
			sim.free_all()
			_check_fight(r, String(d.id), not lead)
			total += r["time"]
		var mean: float = total / seeds.size()
		print("[boss-sim] mid-boss %s mean %.1fs" % [path.get_file(), mean])
		if seeds.size() > 1 and not lead:  # 목표 길이는 씨앗 셋 평균 (보통 실행은 한 판이라 한 판 범위만)
			assert_float(mean).override_failure_message("%s mean %.1fs" % [path, mean]).is_between(15.0, 25.0)


## 셋 무리를 이끄는 우두머리 혼자 싸움 한도 (셋 기준 체력이라 혼자 오래 걸림, 사임당 사마귀 60초에 체력 111~259 남음).
const LEAD_LIMIT := 120.0
## 무리 셋 한 판 상한 (초). 순신만 130: 해일검기가 제자리 칼바람(반경 250)이 된 뒤 흩어진 셋(경복궁·초충도)에 칼끝이
## 덜 닿아 길어짐 — 시험 기준 변경 1건 (메인 승인 12-09; 칼질하며 미끄러지기는 12씨앗 경보에서 한산 30→44로 너무 쉬워져 뺌).
const TRIO_LIMIT := {"yi_sun_sin": 130.0}
## 한 판이 상한에 붙는 칸은 씨앗 셋 평균으로 본다 (test_v05_mid_trio_sim AVG_CELLS와 같은 방식): 이긴 판 ≥ 씨앗-1, 평균 ≤ 상한.
## 경복궁 순신 (시험 기준 변경 1건, 메인 12-09): 칼바람 봇 고침 뒤 씨앗 11이 130초에 우두머리 hp 2를 남김 (전 128.6초).
const AVG_CELLS := {"gyeongbokgung_1433/yi_sun_sin": [11, 23, 37]}


func _check_fight(r: Dictionary, label: String, timed: bool = true) -> void:
	assert_bool(r["won"]).override_failure_message(label).is_true()
	assert_int(r["phase"]).is_equal(2)
	if timed:
		assert_float(r["time"]).override_failure_message("%s %.1fs" % [label, r["time"]]).is_between(10.0, 32.0)  # 고른 패마다 흔들림 (평균은 위에서 15~25)
	print("[boss-sim] mid-boss rhythm %s: stun %.0f%%, lock %.1fs" % [label, FightRhythm.stun_ratio(r) * 100.0, FightRhythm.longest_gap(r)])
	assert_array(FightRhythm.problems(r, label, 6.0)).is_empty()  # 막힘 6초 (휘청 뺀 간격) · 묶임 · 휘청 비율 (FightRhythm)
	var w: Array = r["struck"]
	for i in range(1, w.size()):
		var prev: EnemyAttackData = w[i - 1]
		if prev.follow_up != w[i]:  # 같은 꼴 연달아 아님 — 뛰어들기·솟기(leap)는 내려치기와 다른 수로 본다 (그림자가 따라와 내 자리에 떨어짐)
			assert_int(_shape(w[i] as EnemyAttackData)).override_failure_message("%s same shape twice: kind %d leap %s → kind %d leap %s, step %d" % [label, prev.kind, prev.leap, (w[i] as EnemyAttackData).kind, (w[i] as EnemyAttackData).leap, i]).is_not_equal(_shape(prev))


static func _shape(a: EnemyAttackData) -> int:
	return BossPatternPicker.shape_of(a)


## 한산 4물결 중간 우두머리 무리 (돌격·조총 3연사·북잡이): 네 영웅 (중장 물결까지 성장한 사본) 모두 이기고, 셋 다 잡는 데
## 포격선 없이 씨앗 평균 50~100초 (기록용) — 한산 판에서는 포격선(#114)이 무리에도 맞아 약 절반, 실제 목표 30~40초는
## tests/test_hansan_full_run.gd (HH_HANSAN=1)로 잰다. 보통 실행은 씨앗 하나라 한 판 15~120초만. HH_SLOW=1이면 씨앗 셋 × 피하기·서툰 사람, 피해를 로그로.
## 다른 무대의 무리 셋 (만주 백인장·명궁·무당 …)도 같은 틀로 이기고 한 판 15~120초인지 본다 (평균 목표는 장치와 함께 한 판 전체로).
func test_hansan_trio_fight() -> void:
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var stage := load("res://data/stages/%s.tres" % id) as StageTheme
		var group: Array = (stage.waves.waves[FoeHuntPlan.mid_wave(stage.waves)] as WaveData).elite_group
		if not group.is_empty():
			await _stage_trio(id, group)


func _stage_trio(id: String, group: Array) -> void:
	var slow := OS.get_environment("HH_SLOW") == "1"
	var seeds := [11, 23, 37] if slow else [11]
	var heroes: Array = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
	if OS.get_environment("HH_ONLY_HERO") != "":
		heroes = [OS.get_environment("HH_ONLY_HERO")]
	for hero in heroes:
		var c: Array = HERO_REACH[hero]
		var total := 0.0
		var hurt: Array = []
		var avg: Array = AVG_CELLS.get("%s/%s" % [id, hero], [])
		var cell_seeds: Array = seeds if avg.is_empty() or slow else avg
		var wins := 0
		for s in cell_seeds:
			for miss in ([0.0, BossSim.SLOPPY_MISS] if slow else [0.0]):
				var r := await _trio(group, hero, c, s, miss, id)
				print(BossSim.line("trio %s %s seed %d %s" % [id, hero, s, "dodge" if miss == 0.0 else "sloppy"], r))
				if miss > 0.0:
					hurt.append(r["damage"])
					continue
				wins += 1 if r["won"] else 0
				total += r["time"]
				if not avg.is_empty():
					continue  # 평균 칸: 판마다 말고 아래에서 셋을 함께 본다
				assert_bool(r["won"]).override_failure_message("trio %s seed %d" % [hero, s]).is_true()
				assert_float(r["time"]).override_failure_message("trio %s %.1fs" % [hero, r["time"]]).is_between(15.0, float(TRIO_LIMIT.get(hero, 120.0)))
				assert_int(r["max_threats"]).is_less_equal(EnemyAttack.max_concurrent)
				print("[boss-sim] trio rhythm %s %s seed %d: stun %.0f%%, lock %.1fs, free %.1fs" % [id, hero, s, FightRhythm.stun_ratio(r) * 100.0, FightRhythm.longest_gap(r), 0.0 if r["gaps_free"].is_empty() else float(r["gaps_free"].max())])
				assert_array(FightRhythm.problems(r, "trio %s %s seed %d" % [id, hero, s], TRIO_FREE_MAX)).is_empty()
		var mean: float = total / cell_seeds.size()
		if not avg.is_empty():
			assert_int(wins).override_failure_message("trio %s %s wins %d/%d" % [id, hero, wins, cell_seeds.size()]).is_greater_equal(cell_seeds.size() - 1)
			assert_float(mean).override_failure_message("trio %s %s mean %.1fs" % [id, hero, mean]).is_between(15.0, float(TRIO_LIMIT.get(hero, 120.0)))
		print("[boss-sim] trio %s %s mean %.1fs, sloppy damage %s" % [id, hero, mean, str(hurt)])
		if slow and id == "hansan_1592":
			assert_float(mean).override_failure_message("trio %s mean %.1fs" % [hero, mean]).is_between(50.0, 100.0)


## 셋 싸움 막힘 상한 (휘청 뺀 간격, 이끄는 우두머리 기준): 셋이 번갈아 쳐서 한 명의 간격은 혼자일 때보다 길다.
const TRIO_FREE_MAX := 9.0


const HERO_REACH := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0],
	"shin_saimdang": [150.0, 240.0]}


func _trio(group: Array, hero: String, c: Array, s: int, miss: float, stage_id: String = "") -> Dictionary:
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.MID, stage_id)  # 그 무대 중장 물결까지 성장
	var h: HeroData = grown[0]
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = h
	sim.start_hp_ratio = grown[2]  # 물결에서 깎인 채 (게임처럼, 시뮬 맞추기 #6)
	if stage_id != "":
		sim.on_stage(stage_id, h)  # 그 전장의 지도 칸·원정 덤 (게임과 같게, 시뮬 맞추기 #5)
	var scaled: Array = group.map(func(d: EnemyData) -> EnemyData: return BossHpScale.for_hero(ChaseSwitch.patch(ResourceLoader.load(d.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData), h))  # 보고용 전·후
	await sim.setup(scaled[0], s)
	for i in range(1, scaled.size()):
		sim.group.append(sim.spawner.spawn_elite(Vector2(-220 + 440 * (i - 1) / maxf(scaled.size() - 2, 1), -300), scaled[i]))
	sim.miss_rate = miss
	var r := sim.run(BossSim.Bot.DODGE, float(TRIO_LIMIT.get(hero, 120.0)))
	sim.free_all()
	return r
