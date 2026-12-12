class_name BossBreakTally
extends RefCounted
## 자동 플레이 (game_autopilot) 우두머리 묶임·무력화 기록: 기절·무력화로 묶인 시간 합·최장 연속 (핀 고정 점검 12-10),
## 무력화 수·그로기 수·무력화 사이 틈, 기술/평타가 깎은 게이지 몫 (기술 무력화 12-13, BossSkillBreak.STATS).
## 결과 줄: [vs-bosscc] <영웅> fight <초> cc <초> max <초> breaks <n> groggy <n> gap_min <초> gap_avg <초> sk <맞음>/<몫> bs <맞음>/<몫>


## 물리 틱 하나 (우두머리 e, 틱 길이 dt): r에 쌓는다.
static func tick(e: Enemy, r: Dictionary, dt: float) -> void:
	var run := float(r.get("_cc_run", 0.0)) + dt if e.is_stunned() else 0.0
	r["_cc_run"] = run
	r["boss_cc_t"] = float(r.get("boss_cc_t", 0.0)) + (dt if run > 0.0 else 0.0)
	r["boss_cc_max"] = maxf(float(r.get("boss_cc_max", 0.0)), run)
	var br := BossBreak.broken(e)
	if br and not bool(r.get("_broken", false)):  # 무력화가 막 열림
		var at: Array = r.get("_break_at", [])
		at.append(EnemyAttack.now_sec())
		r["_break_at"] = at
		if e.has_meta(BossFrame.GROGGY):
			r["groggy"] = int(r.get("groggy", 0)) + 1
	r["_broken"] = br
	if e.has_meta(BossSkillBreak.STATS):
		r["_sb"] = e.get_meta(BossSkillBreak.STATS)


static func line(hero: String, r: Dictionary) -> String:
	var at: Array = r.get("_break_at", [])
	var gaps: Array[float] = []
	for i in range(1, at.size()):
		gaps.append(float(at[i]) - float(at[i - 1]))
	var gmin := -1.0
	var gsum := 0.0
	for g in gaps:
		gmin = g if gmin < 0.0 else minf(gmin, g)
		gsum += g
	var sb: Array = r.get("_sb", [0, 0.0, 0, 0.0])
	return "[vs-bosscc] %s fight %.1f cc %.1f max %.1f breaks %d groggy %d gap_min %.1f gap_avg %.1f sk %d/%.3f bs %d/%.3f" % [hero,
		float(r["boss"]), float(r.get("boss_cc_t", 0.0)), float(r.get("boss_cc_max", 0.0)), at.size(), int(r.get("groggy", 0)),
		gmin, gsum / gaps.size() if not gaps.is_empty() else -1.0, int(sb[0]), float(sb[1]), int(sb[2]), float(sb[3])]
