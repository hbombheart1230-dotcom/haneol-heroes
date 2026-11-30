extends GdUnitTestSuite
## A8 원인 확인 (2026-11-30): 세종이 만주 씨앗 11(장치 없음)·초충도 씨앗 23(풀숲)에서 우두머리 전에 쓰러졌다.
## 4번 '넓게'(aim_body_reach 1.0)가 붙은 적을 덜 맞혀서인지 — 같은 판을 1.0 / 0.6 / 0.0(예전 모양)으로 돌려
## 결과·받은 피해 출처(by)·기술 칸별 맞힘을 한 줄씩 남긴다. 측정용: 판정은 하지 않는다 (sim 층).

const CASES := [["manchuria_395", 11, false], ["chochungdo", 23, true]]
const REACH := [1.0, 0.6, 0.0]
const SLOT := {SkillCaster.Slot.TAP: "1평타", SkillCaster.Slot.DASH: "2내닫기", SkillCaster.Slot.CHARGE: "4모으기", SkillCaster.Slot.COUNTER: "3반격"}


func after_test() -> void:
	BossSim.reset_globals()


func _run(stage_id: String, s: int, hz: bool, reach: float) -> Dictionary:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % stage_id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	st.hero_hint = HazardRuns.HINTS["sejong"]
	var copies: Array[StageHazardData] = []
	for h in st.hazards:
		copies.append(h.duplicate() as StageHazardData)
	st.hazards = copies
	var sim := StageSim.new(self)
	sim.contact = false
	sim.use_hazards = hz
	sim.dodge_hazards = true
	await sim.setup_stage(st, s)
	var sk := sim.caster.kit.charge as ConstellationSkill
	var keep := sk.aim_body_reach
	sk.aim_body_reach = reach
	var hits := {}
	var casts := {}
	sim.caster.skill_cast.connect(func(slot: SkillCaster.Slot, n: int) -> void:
		var k: String = SLOT.get(slot, str(slot))
		hits[k] = int(hits.get(k, 0)) + n
		casts[k] = int(casts.get(k, 0)) + 1)
	var r := sim.run_waves()
	sk.aim_body_reach = keep  # 캐시된 영웅 자원을 다음 판·다음 시험에 남기지 않는다
	sim.free_all()
	print("[hazard-sim] sejong-aim %s seed %d %s reach %.1f: %s at %.1fs, damage %d, by %s, hits %s, casts %s" % [
		stage_id, s, "hazard" if hz else "no hazard", reach,
		"BOSS" if r["boss"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], r["damage"], str(r["by"]),
		str(hits), str(casts)])
	return r


func test_sejong_aim_reach_on_failed_seeds() -> void:
	for c in CASES:
		for reach in REACH:
			var r: Dictionary = await _run(c[0], c[1], c[2], reach)
			assert_bool(r.has("time")).is_true()
