class_name HazardRuns
extends RefCounted
## 무대 장치 시뮬 도우미 (tests/test_*_sim.gd): StageSim 한 판을 장치 켜고/끄고, 영웅을 바꿔 (원정) 돌린다.
## share = 판 내내 맞은 피해의 합 ÷ 체력 (SimCounters.count_hurt, 2026-12-24). 전엔 끝에 모자란 체력이라 물결마다 회복한 뒤엔 늘 0에 가까웠다.
## 기준(시험마다 SHARE_MAX) = 씨앗 열둘 (한 프로세스에 한 판)의 평균 + 3 × 표준편차 ÷ √3을 0.05로 올림 (씨앗 셋 평균과 견주므로).
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.
## tweak(st)로 장치 수치를 판마다 바꿔 비교할 수 있다 (무대는 판마다 새로 읽어 다른 판에 남지 않는다).

const HINTS := {"yi_sun_sin": "순신", "gwanggaeto": "광개토", "sejong": "세종", "shin_saimdang": "사임당"}


static func run(suite: Node, stage_id: String, hero_id: String, s: int, hz: bool, dodge: bool = true,
		tweak: Callable = Callable(), tag: String = "") -> Dictionary:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % stage_id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	st.hero_hint = HINTS[hero_id]
	var copies: Array[StageHazardData] = []
	for h in st.hazards:
		copies.append(h.duplicate() as StageHazardData)
	st.hazards = copies
	if tweak.is_valid():
		tweak.call(st)
	var sim := StageSim.new(suite)
	sim.contact = false
	sim.use_hazards = hz
	sim.dodge_hazards = dodge
	await sim.setup_stage(st, s)
	var r := sim.run_waves()
	sim.free_all()
	var hp := float((load("res://data/heroes/%s.tres" % hero_id) as HeroData).max_hp)
	r["share"] = r["damage"] / hp
	_all.append(r)
	var extra := PackedStringArray()
	for k in r:
		if String(k).begins_with("cover_") or String(k).begins_with("fire_") or String(k).begins_with("grass_"):
			extra.append("%s %s" % [k, str(r[k])])
	print("[hazard-sim] %s %s seed %d %s%s: %s at %.1fs, damage %d (%.2f of hp) %s" % [stage_id, hero_id, s,
		"hazard" if hz else "no hazard", (" " + tag) if tag != "" else "",
		"BOSS" if r["boss"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], r["damage"], r["share"], ", ".join(extra)])
	return r


## 이 시험에서 돌린 모든 판을 합쳐 적에게 한 번 맞을 때 몫을 본다 (시험마다 마지막에, 새 판을 돌리지 않는다).
## 씨앗 열둘에서 잰 값은 0.14~0.16, 셋씩 묶어도 0.19까지 — 적 피해가 두 배면 넘는다. 맞은 수가 적으면 뜻이 없어 다섯 번부터.
const HIT_MAX := 0.21
static var _all: Array = []


static func start_suite() -> void:
	_all.clear()


static func check_hits(suite: GdUnitTestSuite) -> void:
	var n := 0
	for r: Dictionary in _all:
		n += int(r["hurts"]) - int(r["hz_ticks"])
	var share := SimCounters.hit_share(_all)
	print("[hazard-sim] 적에게 한 번 맞을 때 몫 %.3f (%d판 %d번, 기준 %.2f)" % [share, _all.size(), n, HIT_MAX])
	suite.assert_int(n).override_failure_message("맞은 수 %d: 너무 적어 못 잰다" % n).is_greater_equal(5)
	suite.assert_float(share).override_failure_message("적에게 한 번 맞을 때 체력의 %.2f" % share).is_less(HIT_MAX)


static func mean(rs: Array, key: String) -> float:
	var t := 0.0
	for r: Dictionary in rs:
		t += float(r.get(key, 0.0))
	return t / maxf(rs.size(), 1)
