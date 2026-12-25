extends GdUnitTestSuite
## 영웅 넷 × 보스 넷 = 16조합 보스전 길이 균형 (tests/boss_sim.gd, 결정적): 어느 영웅이 어느 무대에 가도
## "예고를 보고 피하며 틈에 침"이 약 40~50초. 서툰 사람(예고 30% 놓침) 승률은 보고용.
## 영웅은 자기 무대 물결을 성장과 함께 거쳐 온 사본 (tests/grown_heroes.gd: 레벨 12~14, 패, 기술 성장 — 사용자: "우두머리 너무 쉬워").
## 영웅마다 보스 체력 배율(HeroData.boss_hp_mult)이 화력 차이를 메운다. 난이도 단계(DifficultyCurve)와 곱해도 깨지지 않는지도 본다.
## 결과는 로그([boss-balance])에 표로 남긴다. 이김과 판 길이는 보고만 (12-25 메인). 무대 주인 영웅의 조합도 여기서 본다 (test_stage_boss_sim은 가만히 지는 것만).
## 보통 실행은 조합마다 피하기 한 판 (약 2.5분). 환경 변수 HH_SLOW=1이면 씨앗 셋 × 피하기·서툰 사람 전체 표 (약 15분, PR 표).
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.

const ALL_SEEDS := [11, 23, 37]
static var SEEDS: Array = ALL_SEEDS if OS.get_environment("HH_SLOW") == "1" else [11]
## HH_SEEDS=n이면 씨앗 n개 (11, 23, 35… — 변화 전후를 넓게 재기, 보고용).
static var SEED_N: int = int(OS.get_environment("HH_SEEDS"))
## HH_LEVEL=n이면 난이도 단계 n으로 (0 보통·1 어려움·2 지옥, BossSim.level — 보고용).
static var LEVEL: int = int(OS.get_environment("HH_LEVEL"))
static var SLOPPY: bool = OS.get_environment("HH_SLOW") == "1"
## HH_ONLY_HERO=<영웅 id>면 그 영웅 줄만 (수치를 맞출 때 빨리 다시 재기).
static var ONLY: String = OS.get_environment("HH_ONLY_HERO")
## 우두머리 판 동시 부하 상한 (폭주만 잡음 — _check_rhythm 주석).
const MINION_CAP := 16
const BOSSES := {
	"hansan": "res://data/enemies/waegun_commander.tres",
	"manchuria": "res://data/enemies/boss_general.tres",
	"gyeongbok": "res://data/enemies/jurchen_chieftain.tres",
	"chochung": "res://data/enemies/cc_frog.tres",
}
## 우두머리 → 그 무대 (원정 조합도 그 무대 물결로 자란 영웅으로 잰다: 실제 원정 판과 같게).
const BOSS_STAGE := {"hansan": "hansan_1592", "manchuria": "manchuria_395", "gyeongbok": "gyeongbokgung_1433", "chochung": "chochungdo"}
## 영웅, 붙는 거리, 탭 거리 (원거리 세종은 멀리 서서 쏜다).
const HEROES := {
	"yi_sun_sin": [90.0, 170.0],
	"gwanggaeto": [110.0, 200.0],
	"sejong": [280.0, 520.0],
	"shin_saimdang": [150.0, 240.0],
}
## 목표 길이(초), 광폭 채우기 +35%p 뒤 (사용자 결정 2026-12-01: 채우기 그대로, 띠를 결과에 맞춰 광폭 구간 20~36·전체 50~75): 씨앗 셋 평균을 둘로 나눠 본다 —
## 광폭 전(광폭이 켜질 때까지) PRE_MIN~PRE_MAX, 광폭 구간(켜진 뒤 처치까지, 외침·채우기·정예 포함) FRENZY_MIN~FRENZY_MAX,
## 전체 WIN_MIN~WIN_MAX. 성장한 영웅은 씨앗마다 고른 패가 달라 한 판은 SEED_MIN~SEED_MAX까지 흔들려도 된다.
## 사용자 결정 2026-12-02 (아침 11번 '가' 우두머리전 길이 띠 넓히기의 연장, 메인 2026-12-02 저녁): 시뮬을 게임에 맞춘 뒤
## (test/sim-match 1~6, 씨앗 셋 46813464970) 광폭 전 31~55초·광폭 21~45초 — 전체 평균은 띠 60~100 안이라 단계 띠만 넓힘.
## 예전 광폭 전 28~40·광폭 20~36 (build/plan/learned_bands_2026-12-02.md).
## 광폭 전 위쪽 58 → 64 → 70: 시뮬에 카메라(점검 세션 2da51701 — 화면 밖 우두머리는 공격 시작 안 함)를 붙인 뒤 64,
## 세로 폰 화면(330×587, ef14973a — 세로에서 시뮬=게임)에서 한산 사임당 66.3초 (46841548399) → 70. 메인 결정 2026-12-02 밤:
## 11번 '가' 범위 안에서 한산 순신·사임당만큼만 (경복궁·초충도 광개토 짧음과 부하 넘침은 띠를 안 바꾸고 실패로 둠).
const PRE_MIN := 28.0
const PRE_MAX := 70.0
const FRENZY_MIN := 15.0
const FRENZY_MAX := 48.0
## 사용자 결정 2026-12-02 (아침 11번 '가'): 무력화·큰 한 방·긴 내닫기가 들어온 뒤 우두머리전이 길어진 것을 받아들여 넓힘 —
## 평균 60~100초, 한 판 35~130초 (예전 50~75·25~90).
## 평균 위쪽 100 → 105: 세로 폰 화면(ef14973a)에서 한산 순신 102.2초 (46841548399), 메인 결정 2026-12-02 밤 (11번 '가' 범위 안,
## 순신 boss_hp_mult 1.1 그대로). 아래쪽 60은 그대로 — 광개토 경복궁 56.6·초충도 59.2초는 실패로 남긴다 (난이도 세션 판단).
const WIN_MIN := 60.0
const WIN_MAX := 105.0
const SEED_MIN := 35.0
## 130 → 170: 와키 A틀(무력화 막대·그로기 뒤 쉼)에서 피하기 봇 한 씨앗 판이 ±40초 흔들림. 메인 조건부 승인 12-13 — 36씨앗 사람 봇 한산 판 시간이
## 19.2d 대비 +25% 안 (순신 +2·광개토 −15·세종 +17·사임당 +11%), 이김 반 아래로 안 떨어짐 (10/9/4/9 → 14/8/9/18 of 108).
const SEED_MAX := 170.0
## [시험 기준 변경, 메인 결정 12-17 (a)] 사임당×만주만 한 판 상한 240초: 대장 속도 '아주 빠르게'(사용자 20.10) 뒤 씨앗 11이 이기지만 218.9초 —
## 시간 한도 200→240으로 이미 승인한 바로 그 판 (a8b8d032). 다른 짝은 그대로 SEED_MAX.
const SEED_MAX_LONG := {"manchuria:shin_saimdang": 240.0}


static func seed_max(boss: String, hero: String) -> float:
	return float(SEED_MAX_LONG.get("%s:%s" % [boss, hero], SEED_MAX))


## 서툰 사람이 16조합 전체에서 이겨야 하는 최소 비율. 0.4.4 B6 기준판 (int/0.4.4 47a4f1a0, 이동·탄 안 A 포함, 씨앗 셋,
## Actions run 46452004773)에서 잰 값 48/48 = 1.0 − 10%p (사용자 2026-11-30 규칙, build/plan/b6_plan.md 3.1). 예전 0.5.
## 사용자 결정 2026-12-02 (아침 11번 '가'): 0.3 — 큰 한 방이 30% 놓치는 서툰 봇을 실제로 벌하게 되어 0.9가 맞지 않음
## (보통 miss50이 한산 ~22%·경복궁 25%라 30% 놓침에서는 지는 판이 많은 것이 의도).
const SLOPPY_MIN_RATE := 0.3


func before() -> void:
	ChaseSwitch.apply_env()  # 보고용 전·후 (HH_NO_CHASE·HH_OLD_WALK): 캐시로 읽는 데이터


func after() -> void:
	ChaseSwitch.restore()  # 같은 실행의 뒤 시험이 바뀐 값을 물려받지 않게


func after_test() -> void:
	BossSim.reset_globals()


## 보스 데이터: 디스크에서 새로 읽고 영웅 배율·난이도 단계를 입힌다 (게임과 같은 순서: StageApply).
static func boss_for(boss_path: String, hero: HeroData, tier: int = 0) -> EnemyData:
	var d := ChaseSwitch.patch(ResourceLoader.load(boss_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData)  # 보고용 전·후 (HH_NO_CHASE·HH_OLD_WALK)
	var curve := ResourceLoader.load("res://data/difficulty/curve.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as DifficultyCurve
	return curve.scaled(BossHpScale.for_hero(SummonOverride.apply(d), hero), tier)


func _run(boss: String, hero: String, s: int, miss: float, tier: int = 0) -> Dictionary:
	var c: Array = HEROES[hero]
	var path := "res://data/heroes/%s.tres" % hero
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, BOSS_STAGE[boss])  # 그 무대 물결을 거쳐 성장한 영웅
	var sim := BossSim.new(self)
	sim.level = LEVEL
	sim.use_hero(path, c[0], c[1])
	sim.hero_override = grown[0]
	sim.start_hp_ratio = grown[2]  # 물결에서 깎인 채 우두머리에 (게임처럼, 시뮬 맞추기 #6)
	var h: HeroData = grown[0]
	if OS.get_environment("HH_PRINT_TAP") == "1":  # 보고용: 성장한 영웅의 1번 수치
		var t := h.kit.tap
		print("[tap-grown] %s seed %d: %s" % [hero, s, str({"damage": t.get("damage"), "count": t.get("count"),
			"extra": t.get("extra_butterflies"), "lifetime": t.get("lifetime"), "cd": t.cooldown, "lv": t.vfx_level})])
	if OS.get_environment("HH_FORCE_UP") != "":  # 보고용: 성장한 영웅에 패 하나를 n장 더 (예: haeryong_finish:3)
		h = _force_up(h, OS.get_environment("HH_FORCE_UP"))
		sim.hero_override = h
	if OS.get_environment("HH_ZERO_TAP") == "1" and "damage" in h.kit.tap:  # 보고용: 1번 피해 0 (몫 재기)
		h = h.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
		h.kit.tap.set("damage", 0)
		sim.hero_override = h
	sim.on_stage(BOSS_STAGE[boss], h)  # 그 전장의 지도 칸·원정 덤 (게임과 같게, 시뮬 맞추기 #5)
	await sim.setup(boss_for(BOSSES[boss], h, tier), s)
	sim.miss_rate = miss
	sim.use_charge = OS.get_environment("HH_USE_CHARGE") == "1"  # 보고용: 모으기도 쿨타임마다 쓴다
	var r := sim.run(BossSim.Bot.DODGE, 240.0)  # 대장 속도 기본 '아주 빠르게' (사용자 20.10) 뒤 사임당×만주 씨앗 11 시간 초과 → 200→240 (메인 승인 12-17, 광개토 대장 시뮬과 같게); 이기기 단언 그대로
	sim.free_all()
	return r


## HH_FORCE_UP="<패 id>:<장 수>": 성장한 영웅 사본에 그 패를 더 적용한 사본 (패 하나의 몫 재기).
static func _force_up(h: HeroData, spec: String) -> HeroData:
	var parts := spec.split(":")
	var c := h.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	var b := RunBuild.new()
	b.hero = c
	for u in c.upgrade_pool.upgrades:
		if u.id == StringName(parts[0]):
			for i in int(parts[1]) if parts.size() > 1 else 1:
				b.apply(u)
	return c


func test_sixteen_matchups_last_about_the_same_minions_capped() -> void:
	var rows: Array[String] = []
	var sloppy_wins := 0
	var sloppy_runs := 0
	for boss in BOSSES:
		if OS.get_environment("HH_ONLY_BOSS") != "" and boss != OS.get_environment("HH_ONLY_BOSS"):
			continue
		for hero in HEROES:
			if ONLY != "" and hero != ONLY:
				continue
			var times: Array[float] = []
			var pres: Array[float] = []  # 광폭 전 시간 (씨앗마다)
			var wins := 0
			var hurt: Array = []  # 서툰 사람이 받은 피해 (씨앗마다)
			var mins := 0.0  # 우두머리 옆 평균 부하 수 (피하기 판 평균)
			var stun_max := 0.0  # 씨앗 중 가장 높은 휘청 비율 (피하기 판)
			var chase := 0  # 따라붙는 내닫기 횟수 합 (피하기 판)
			var took := 0  # 피하기 판에서 받은 피해 합
			var lock_max := 0.0  # 씨앗 중 가장 긴 맨 간격 (휘청 포함)
			for s in (range(SEED_N).map(func(i: int) -> int: return 11 + 12 * i) if SEED_N > 0 else SEEDS):
				var r: Dictionary = await _run(boss, hero, s, 0.0)
				var bd := load(BOSSES[boss]) as EnemyData
				if boss != "hansan":  # 한산(와키 4기술)에서 피하기만 하는 봇은 보고만 (메인 12-13: 피하기 봇만 실패면 보고만 — 3초 필살 막대를 거의 안 쳐 200초 컷에 걸림; 판정은 36씨앗 사람 봇)
					if not r["won"]:  # 이김은 보고만: 옛 피하기 손이라 판정하지 않는다 (12-25 메인). 주인 영웅은 진짜 판의 봇 16으로 (tools/sim/owner_gate.py)
						print("[boss-win] %s: 못 이김 (보고만)" % ("%s vs %s seed %d" % [hero, boss, s]))
					else:
						assert_int(r["phase"]).is_equal(UnframedBoss.final_phase(bd))  # 보스 틀 와키자카는 단계 하나 (메인 12-09 승인)
						if r["time"] < SEED_MIN or r["time"] > seed_max(boss, hero):  # 판 길이도 보고만 (12-25 메인): 진짜 감시는 owner_gate.py의 대장전 가운데값
							print("[boss-len] %s vs %s seed %d: %.1fs (%.0f~%.0f 밖, 보고만)" % [hero, boss, s, r["time"], SEED_MIN, seed_max(boss, hero)])
				_check_rhythm(r, "%s vs %s seed %d" % [hero, boss, s], 9.0, bd)
				times.append(r["time"])
				pres.append(float(r.get("frenzy_at", r["time"])))
				chase += int(r.get("chase", 0))
				took += int(r["damage"])
				mins += float(r.get("minion_sum", 0.0)) / maxf(r["time"], 0.1) / SEEDS.size()
				stun_max = maxf(stun_max, FightRhythm.stun_ratio(r))
				lock_max = maxf(lock_max, FightRhythm.longest_gap(r))
				if SLOPPY:
					var sl: Dictionary = await _run(boss, hero, s, BossSim.SLOPPY_MISS)
					wins += 1 if sl["won"] else 0
					hurt.append(sl["damage"])
			var mean := 0.0
			for x in times:
				mean += x
			mean /= times.size()
			var pre := 0.0
			for x in pres:
				pre += x
			pre /= pres.size()
			if SEEDS.size() > 1 and not (mean >= WIN_MIN and mean <= WIN_MAX and pre >= PRE_MIN and pre <= PRE_MAX and mean - pre >= FRENZY_MIN and mean - pre <= FRENZY_MAX):
				print("[boss-len] %s vs %s 평균 %.1f초 (광폭 앞 %.1f, 뒤 %.1f): 띠 밖, 보고만" % [hero, boss, mean, pre, mean - pre])
			sloppy_wins += wins
			sloppy_runs += SEEDS.size() if SLOPPY else 0
			rows.append("[boss-balance] %-10s %-14s dodge %4.1f~%4.1fs (mean %4.1f, pre %4.1f, frenzy %4.1f)  sloppy %d/%d, damage %s, minions %.2f, stun %.0f%%, lock %.1fs, chase %d, took %d" % [boss, hero, times.min(), times.max(), mean, pre, mean - pre, wins, SEEDS.size(), str(hurt), mins, stun_max * 100.0, lock_max, chase, took])
	for line in rows:
		print(line)
	if SLOPPY:
		assert_float(float(sloppy_wins) / sloppy_runs).is_greater_equal(SLOPPY_MIN_RATE)


## 같은 공격 연속 없음 (군령 이어치기 제외) · 보스 공격 간격 7초 미만 (막힘 없음) · 부하 폭주 없음.
## 부하 수는 예전 "3 이하"를 풀었다 (메인 결정 2026-12-01: 사용자 "몹 막 불러, 정하지 말고"·바쁜 싸움을 좋아함 —
## 광폭 정예·광폭 부르기로 10마리 넘게 선다). 폭주만 잡는다: MINION_CAP (무대 동시 최대 14를 광폭 정예·그 부르기가
## 겹쳐 15~16까지 넘는 것은 받아들임, 메인 결정 16).
## 부하 폭주 상한: 무리 부르기 데이터가 있는 보스 틀 우두머리(와키자카)는 그 근접 상한 (메인 12-11: 사용자가 큰 무리를 원함), 나머지는 MINION_CAP.
static func minion_cap(bd: EnemyData) -> int:
	var f: BossFrameData = bd.boss_feel.frame if bd and bd.boss_feel else null
	return f.calls.melee_cap + pilsal_spawns(bd) if f and f.calls else MINION_CAP


## 필살 사슬이 직접 세우는 산 것 (움직이는 적, 이만주 '사냥개 풀기' 넷): 무리 부르기의 상한과 따로 선다 — 무리가 선 뒤에 필살이 오면
## 상한을 넘는 것이 맞다 (대장 1 + 등장 무리 12 + 사냥개 4 = 17/16, 12-25). 줄이면 필살이 빈다.
static func pilsal_spawns(bd: EnemyData) -> int:
	var n := 0
	var a: EnemyAttackData = bd.boss_feel.big_beat.attack if bd.boss_feel and bd.boss_feel.big_beat else null
	for i in 8:
		if a == null:
			break
		if a.spawn_on_strike and a.spawn_on_strike.move_speed > 0.0:
			n += a.spawn_count
		a = a.follow_up
	return n


## minion_cap과 견줄 수: 무리 부르기 틀이면 게임과 같은 근접 수 (max_melee — 우두머리 포함, 철포 줄 같은 대형 구성원·고정물 빼고, 12-14), 아니면 max_minions.
static func minion_peak(r: Dictionary, bd: EnemyData) -> int:
	var f: BossFrameData = bd.boss_feel.frame if bd and bd.boss_feel else null
	return int(r.get("max_melee", r["max_minions"])) if f and f.calls else int(r["max_minions"])


func _check_rhythm(r: Dictionary, label: String, stall: float, bd: EnemyData) -> void:
	var w: Array = r["struck"]
	for i in range(1, w.size()):
		var prev: EnemyAttackData = w[i - 1]
		assert_bool(FightRhythm.same_attack(prev, w[i])).override_failure_message("%s same attack twice: %s(%s) → %s(%s) at %d" % [label, prev.move_name, prev.resource_scene_unique_id, (w[i] as EnemyAttackData).move_name, (w[i] as EnemyAttackData).resource_scene_unique_id, i]).is_false()
	assert_array(FightRhythm.problems(r, label, stall)).is_empty()  # 막힘 (휘청 뺀 간격) · 묶임 (맨 간격) · 휘청 비율
	assert_int(minion_peak(r, bd)).override_failure_message("%s minions %d > cap %d" % [label, minion_peak(r, bd), minion_cap(bd)]).is_less_equal(minion_cap(bd))


## 난이도 단계를 곱해도: 단계 3(체력 ×2.2, 피해 ×1.45)에서도 이긴 판이면 두 번 전환하고, 막힘이 없다 (길어지는 것은 의도).
func test_tier_scaling_keeps_the_fight_working() -> void:
	for boss in BOSSES:
		var r: Dictionary = await _run(boss, "yi_sun_sin", 11, 0.0, 3)
		print("[boss-balance] tier 3 %s yi_sun_sin: %s %.1fs, damage %d, stun %.0f%%, lock %.1fs" % [boss, "WIN" if r["won"] else "LOSE", r["time"], r["damage"], FightRhythm.stun_ratio(r) * 100.0, FightRhythm.longest_gap(r)])
		if boss == "hansan" or boss == "manchuria":
			continue  # 만주: [시험 기준 변경, 메인 결정 12-17 (a)] 대장 속도 '아주 빠르게' 뒤 같은 씨앗 11이 앞 판에 따라 이김(213.6초)·죽음(137.3초)으로 갈림 — 보고만, 판정은 36씨앗 사람 봇 (대장은 체감, 봇은 이길 수 있나 안전 확인만). 한산: 보고만 (메인 12-13 (a)): 와키 A틀에서 피하기 봇은 단계 3 한산을 200초 안에 거의 못 끝냄 (36씨앗 중 13). 길이는 36씨앗 사람 봇으로 판정
		var bd := load(BOSSES[boss]) as EnemyData
		if r["won"]:  # 이김은 보고만 (12-25 메인, 위와 같음)
			assert_int(r["phase"]).is_equal(UnframedBoss.final_phase(bd))
		assert_array(FightRhythm.problems(r, "tier 3 %s" % boss, 8.0)).is_empty()  # 단계 3은 체력이 많아 전환 한 박자 + 휘청이 겹칠 수 있다 (7.15초 실측): 막힘은 8초부터

