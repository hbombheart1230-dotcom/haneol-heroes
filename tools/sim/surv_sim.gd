extends "res://tools/sim/game_autopilot.gd"
## 끝없는 싸움 버틴 시간 (메인 12-22: 끝없는 바퀴, 가운데 6~10분·2분 전 짐 10% 이하·40분 안에 끝남). game_autopilot 판 + 판마다 [vs-surv] 줄들.
## Actions: scripts=res://tools/sim/surv_sim.gd, hh_env HH_AP_STAGE=survival_field,HH_AP_HERO=<영웅 id>,HH_AP_LIMIT=2400,
##   HH_HUMAN=1,HH_AP_LEARNED=1,HH_AP_PORTRAIT=1,HH_AP_SEED_BASE=…,HH_AP_SEED_N=12,HH_AP_MISS=0.2
##   HH_AP_ALLCARDS=1이면 판 시작에 모든 패를 끝까지 (가장 무거운 판, tools/sim/all_cards.gd).
## 줄 모으기: tools/sim/surv_report.py (영웅별 버틴 시간·경지·카드 간격·진 까닭).

const SurvProbe := preload("res://tools/sim/surv_probe.gd")
const AllCards := preload("res://tools/sim/all_cards.gd")


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	SurvivalSpawn.last = null
	if st.survival and OS.get_environment("HH_SURV_CAPS") != "":  # 변형 재기: 상한 표 (_ 로 나눔) · 체력 오름
		st.survival.early_cap = PackedFloat32Array(Array(OS.get_environment("HH_SURV_CAPS").split("_")).map(func(x: String) -> float: return float(x)))
		st.survival.cap_holds = true
	if st.survival and OS.get_environment("HH_SURV_EDGE") != "":  # 등장 자리 "min_max_흩어짐" · 들어올 때 빠르기
		var ed := OS.get_environment("HH_SURV_EDGE").split("_")
		st.survival.edge_min = float(ed[0])
		st.survival.edge_max = float(ed[1])
		st.survival.pack_spread = float(ed[2])
	if st.survival and OS.get_environment("HH_SURV_RUSH") != "":
		st.survival.rush_in = float(OS.get_environment("HH_SURV_RUSH"))
	if st.survival and OS.get_environment("HH_SURV_XP") != "":  # 바퀴마다 경험 몫 (_ 로 나눔)
		st.survival.xp_by_round = PackedFloat32Array(Array(OS.get_environment("HH_SURV_XP").split("_")).map(func(x: String) -> float: return float(x)))
	if st.survival and OS.get_environment("HH_SURV_HP") != "":
		st.survival.hp_growth = float(OS.get_environment("HH_SURV_HP"))
	var probe := SurvProbe.new()
	probe.immortal = OS.get_environment("HH_SURV_IMMORTAL") == "1"
	root.add_child(probe)
	if OS.get_environment("HH_AP_ALLCARDS") == "1" and root.get_node_or_null("AllCards") == null:
		var ac := AllCards.new()
		ac.name = "AllCards"
		root.add_child(ac)
	var r: Dictionary = await super(st, hero_path, s, miss)
	var q := SurvivalSpawn.last
	var hero := hero_path.get_file().get_basename()
	var tag := "hero %s seed %d miss %d" % [hero, s, roundi(miss * 100.0)]
	var t := float(r.get("total", 0.0))
	var rk := q.at_round if q else -1
	var sd: SurvivalData = st.survival
	print("[vs-surv] %s result %s survived %.1f killed %d spawned %d recalled %d level %s lv6 %d lv8 %d filler %d round %d hp %.2f dmg %.2f spd %.2f healed %d maxhp %d cards_done %.0f" % [tag,
		r.get("result", "?"), t, q.killed if q else -1, q.spawned if q else -1, q.recalled if q else -1, str(r.get("level", "?")),
		probe.level_at_time(360.0), probe.level_at_time(480.0), probe.filler, rk + 1,
		sd.hp_start * pow(sd.hp_growth, rk) if sd else 0.0, sd.damage_start * pow(sd.damage_growth, rk) if sd else 0.0, pow(sd.speed_growth, rk) if sd else 0.0,
		int(r.get("healed", 0)), int(r.get("max_hp", 0)), q.cards_done_at if q else -1.0])
	for line in probe.round_lines(tag):
		print(line)
	print("[vs-surv-lv] %s: %s" % [tag, ",".join(Array(probe.level_at).map(func(x: float) -> String: return "%.0f" % x))])
	print("[vs-surv-diag] %s: aim_miss %d/%d near_dist %.0f crowded %.3f seen %d %d %d" % [tag, probe.aim_miss, probe.near_ticks,
		probe.dist_sum / maxi(probe.dist_n, 1), float(probe.crowded) / maxi(probe.ticks, 1), probe.seen_at(0.25), probe.seen_at(0.5), probe.seen_at(0.75)])
	var ty = r.get("_tally")
	if ty and r.get("result", "") == "LOSE":
		var by := {}
		for h in ty.hits:
			var k := String(h[8])
			by[k] = int(by.get(k, 0)) + int(h[4])
		print("[vs-surv-hits] %s: %s" % [tag, JSON.stringify(by)])
	probe.queue_free()
	return r
