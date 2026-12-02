class_name MissSweep
extends RefCounted
## 견딜 수 있는 빗나감률 (miss50, 메인 2026-12-02 "테스터: 완전 쉽다, 그냥 맞고 깬다"): 서툰 봇이 예고를 놓치는 몫을
## 0·15·30·45·60%로 훑어 이김률이 50%가 되는 놓침률을 구한다. "사람이 얼마나 실수해도 깨나" 한 숫자.
## 기본 균형 봇 (잘하는 봇 + 판 안 성장, RunSim.DEFAULT_GROW·SimSkilled.on), 자기 전장 한 칸 (원정 아님), LadderRun.run 재사용.
## 전장마다 스위트 하나 (tests/test_miss_sweep_*_sim.gd): 놓침 점마다 시험 하나, 마지막 시험이 [miss50] 줄을 낸다.
## HH_SWEEP_LEVEL=0/1/2(보통·어려움·지옥)일 때만 돈다 (비어 있으면 바로 끝 — 전체 시험에서 무겁지 않게). 클라우드 전용.
## HH_SWEEP_SEEDS=n: 점마다 씨앗 수 (기본 8). 한 프로세스 72판은 클라우드에서 끊겼다 (LadderRun) — 5점 × 8 = 40판.

const POINTS: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]
const LEVEL_NAMES := ["normal", "hard", "hell"]

static var level: int = int(OS.get_environment("HH_SWEEP_LEVEL")) if OS.get_environment("HH_SWEEP_LEVEL") != "" else -1
static var seed_count: int = int(OS.get_environment("HH_SWEEP_SEEDS")) if OS.get_environment("HH_SWEEP_SEEDS") != "" else 8
## HH_SWEEP_SEED_FROM=n: 씨앗을 n번째부터 (한산은 한 프로세스 40판에서 종료 143 — 4판씩 두 번 나눠 돌린다).
static var seed_from: int = int(OS.get_environment("HH_SWEEP_SEED_FROM")) if OS.get_environment("HH_SWEEP_SEED_FROM") != "" else 0
## 전장 id → 놓침 점 → 이김률 (같은 프로세스의 시험끼리 모은다).
static var rates := {}
## 기본은 표시도 보는 봇 (SimDodge.LEARNED). HH_LEARNED=0이면 예고 원만 보는 예전 봇 (메인 2026-12-02, 보스 세션: 경복궁이
## 무력화 뒤 놓침 0%에도 1/8 — 돌진 옆 띠 등 표시를 안 봐서).
static var learned: bool = OS.get_environment("HH_LEARNED") != "0"


## 스위트가 끝나면 봇을 기본값으로 (다른 sim에 표시 보는 봇이 남지 않게).
static func restore() -> void:
	SimDodge.LEARNED = OS.get_environment("HH_LEARNED") == "1"


static func on() -> bool:
	return level >= 0


## 놓침 점 하나: 씨앗 seed_count판, 이김률을 rates에 넣고 [miss-sweep] 줄.
static func point(suite: GdUnitTestSuite, stage: String, miss: float) -> void:
	if not on():
		return
	LadderRun.STAGE = stage
	_probe_env(stage)
	SimDodge.LEARNED = learned  # 표시(BossMark)도 보는 봇 (사람은 표시를 본다, 메인 2026-12-02)
	var wins := 0
	var died: Array = []
	var taken := 0
	for s in seeds():
		var r: Dictionary = await LadderRun.run(suite, s, miss, level, OS.get_environment("HH_SWEEP_AWAY") == "1", 0, false)
		wins += 1 if r["won"] else 0
		taken += LadderRun.taken(r)
		print("[miss-run] %s miss %.0f%% seed %d: %s total %.0fs, boss %.0fs, mem %.0f MB" % [stage, miss * 100.0, s,  # 한산 종료 143 추적
			"WIN" if r["won"] else "LOSE", float(r.get("total", 0.0)), float(r.get("boss_time", 0.0)), OS.get_static_memory_usage() / 1048576.0])
		print("[frenzy-run] %s miss %.0f%% seed %d: died %s death %s killer_big %s frenzy_at %s big %s" % [stage, miss * 100.0, s,  # 탐침
			str(r.get("died_in", "")), str(r.get("death", "")), str(r.get("killer_big", "")), str(r.get("frenzy_at", "")), str(r.get("big", []))])
		print("[gw-probe] %s miss %.0f%% seed %d: mode %s total %.0fs %s" % [stage, miss * 100.0, s, PlayerHurt.GW_MODE, float(r.get("total", 0.0)), PlayerHurt.gw_line()])  # 탐침
		if str(r["died_in"]) != "":
			died.append(str(r["died_in"]))
	print("[eyes-delay] %s miss %.0f%%: %s" % [stage, miss * 100.0, str(SimDodge.delayed)])  # 탐침
	SimDodge.delayed.clear()
	if not rates.has(stage):
		rates[stage] = {}
	rates[stage][miss] = float(wins) / maxf(seeds().size(), 1)
	print("[miss-sweep] %s %s miss %.0f%%: wins %d/%d, taken avg %d, died %s" % [stage, LEVEL_NAMES[level], miss * 100.0, wins,
		seed_count, taken / seed_count, str(died)])


## 이김률 곡선 (놓침 점 순서) → 50% 아래로 처음 내려가는 두 점 사이 선형 보간. 순수 (시험: test_miss_sweep).
## 돌려줌: {"miss50": 0~0.6, 또는 -1 (0%에서도 50% 아래 = 벽), 또는 2 (마지막 점에서도 50% 이상 = 실수해도 깸), "text"}.
static func threshold(points: Array, win_rates: Array) -> Dictionary:
	if win_rates.is_empty() or float(win_rates[0]) < 0.5:
		return {"miss50": -1.0, "text": "wall (0%에서도 이김 50% 아래)"}
	for i in range(1, win_rates.size()):
		var a := float(win_rates[i - 1])
		var b := float(win_rates[i])
		if b < 0.5:
			var m := lerpf(float(points[i - 1]), float(points[i]), (a - 0.5) / (a - b))
			return {"miss50": m, "text": "%.0f%%" % (m * 100.0)}
	return {"miss50": 2.0, "text": ">%.0f%% (다 놓쳐도 깸)" % (float(points[-1]) * 100.0)}


## 마지막 시험: [miss50] 줄 (전장, 난이도, 문턱, 곡선).
static func report(stage: String) -> void:
	if not on():
		print("[miss-sweep] HH_SWEEP_LEVEL 없음 — 건너뜀")
		return
	var got: Dictionary = rates.get(stage, {})
	var wr: Array = []
	var curve: PackedStringArray = []
	for p in POINTS:
		wr.append(got.get(p, 0.0))
		curve.append("%.0f:%.0f%%" % [p * 100.0, float(got.get(p, 0.0)) * 100.0])
	print("[miss50] %s%s %s: %s | curve %s | seeds %d from %d, %s bot%s, grow %s" % [stage, (" " + OS.get_environment("HH_SWEEP_HERO") + (" away" if OS.get_environment("HH_SWEEP_AWAY") == "1" else "")) if OS.get_environment("HH_SWEEP_HERO") != "" else "", LEVEL_NAMES[level], threshold(POINTS, wr)["text"],
		", ".join(curve), seed_count, seed_from, "skilled" if SimSkilled.on else "plain", " learned" if learned else "", str(LadderRun.GROW)])


## 탐침 (probe/manchuria-normal만, 합치지 않음): 캐시 사본을 덮는다 — HH_BOSS_HP=우두머리 최대 체력,
## HH_TRAIT_FROM=성질id.물결-성질id.물결 (보통 normal_from_wave).
static func _probe_env(stage: String) -> void:
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	# _scale_damage(st)  # 데이터 쪽 배율은 안 먹었음 — PlayerHurt.probe_mult로 바꿈
	if OS.get_environment("HH_BOSS_HP") != "" and st.boss:
		st.boss.max_hp = int(OS.get_environment("HH_BOSS_HP"))
	for pair in OS.get_environment("HH_TRAIT_FROM").split("-", false):
		var kv := pair.split(".")
		(load("res://data/enemies/traits/%s.tres" % kv[0]) as EnemyTraitData).normal_from_wave = int(kv[1])


## 씨앗 목록: HH_SWEEP_SEED_BASE가 있으면 base + 7k (k = seed_from..), 없으면 LadderRun.ALL_SEEDS 조각 (탐침: 판 수 늘리기).
static func seeds() -> Array:
	if OS.get_environment("HH_SWEEP_SEED_BASE") == "":
		return LadderRun.ALL_SEEDS.slice(seed_from, seed_from + seed_count)
	var out: Array = []
	for k in range(seed_from, seed_from + seed_count):
		out.append(int(OS.get_environment("HH_SWEEP_SEED_BASE")) + 7 * k)
	return out


## 탐침: HH_ENEMY_DMG=1.25면 그 전장 적(물결·정예 묶음·대형·정예·우두머리)의 모든 공격 피해와 접촉 피해를 그 배로 (캐시 사본, 프로세스마다 한 번).
static var _dmg_done := {}


static func _scale_damage(st: StageTheme) -> void:
	var k := float(OS.get_environment("HH_ENEMY_DMG")) if OS.get_environment("HH_ENEMY_DMG") != "" else 1.0
	if k == 1.0 or _dmg_done.has(st.id):
		return
	_dmg_done[st.id] = true
	var seen := {}
	var list: Array = [st.boss, st.elite]
	for w: WaveData in st.waves.waves:
		list.append_array(w.enemies)
		list.append_array(w.elite_group)
		for f: FormationData in w.formations + w.smarts_formations:
			list.append(f.member)
	for e in list:
		if e is EnemyData and not seen.has(e):
			seen[e] = true
			e.contact_damage = roundi(e.contact_damage * k)
			_scale_res(e, k, seen)
			if e.get("behaviour") and not seen.has(e.behaviour):  # 공격 대부분이 바깥 행동 자원에 있다 (EnemySetup이 beh.attack·patterns를 먼저 씀)
				seen[e.behaviour] = true
				_scale_res(e.behaviour, k, seen)
	print("[dmg-scale] %s x%.2f: %d enemies, %d attacks scaled" % [st.id, k, list.size(), seen.keys().filter(func(x: Object) -> bool: return x is EnemyAttackData).size()])


static func _scale_res(r: Object, k: float, seen: Dictionary) -> void:
	for p in r.get_property_list():
		var v = r.get(p.name)
		var items: Array = v if v is Array else [v]
		for x in items:
			if x is EnemyAttackData and not seen.has(x):
				seen[x] = true
				x.set_meta(&"damage_base", int(x.get_meta(&"damage_base", x.damage)))  # 큰 한 방 문턱은 원래 피해로 (분류가 바뀌지 않게)
				x.damage = roundi(x.damage * k)
				_scale_res(x, k, seen)
			elif x is Resource and not (x is EnemyData) and not (x is Texture) and not (x is Script) and not seen.has(x) and x.resource_path.find("::") >= 0:
				seen[x] = true
				_scale_res(x, k, seen)
