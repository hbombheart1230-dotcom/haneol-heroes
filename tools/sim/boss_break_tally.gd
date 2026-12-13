class_name BossBreakTally
extends RefCounted
## 자동 플레이 (game_autopilot) 우두머리 묶임·무력화 기록: 기절·무력화로 묶인 시간 합·최장 연속 (핀 고정 점검 12-10),
## 무력화 수·그로기 수·무력화 사이 틈, 기술/평타가 깎은 게이지 몫 (기술 무력화 12-13, BossSkillBreak.STATS).
## 필살 앞 셈 성공·실패 (BossBreakCheck.OK/FAIL), 꺾은 군기 수, 우두머리 싸움 동안 영웅이 잃은 체력 (12-13 무력화 막대·깃발 A).
## 결과 줄: [vs-bosscc] <영웅> fight <초> cc <초> max <초> breaks <n> groggy <n> gap_min <초> gap_avg <초> sk <맞음>/<몫> bs <맞음>/<몫>
##   check <성공>/<실패> flags <꺾음>/<세움> hurt <잃은 체력> maxhp <최대 체력>
##   split <그로기 중 깎은 우두머리 체력 %>/<셈 중 %>/<그 밖 %> gt <그로기 초> dist <평균 거리> (사임당 싸움 길이 나눔, 12-13)
##   sig <간판(move_rank SIGNATURE) 친 수> rep <같은 공격(이름)을 바로 잇달아 친 수> (구루시마 4기술 12-13, 기록만)


## 물리 틱 하나 (우두머리 e, 틱 길이 dt): r에 쌓는다.
static func tick(e: Enemy, r: Dictionary, dt: float, p: Player = null) -> void:
	if p and p.health:
		var hp := p.health.current
		var last := int(r.get("_hp", hp))
		r["hurt"] = int(r.get("hurt", 0)) + maxi(last - hp, 0)
		r["_hp"] = hp
		r["maxhp"] = p.health.max
	r["check_ok"] = int(e.get_meta(BossBreakCheck.OK, 0))
	r["check_fail"] = int(e.get_meta(BossBreakCheck.FAIL, 0))
	r["flags"] = "%d/%d" % [int(e.get_meta(BossFlag.BROKEN, 0)), int(e.get_meta(BossFlag.PLANTED, 0))]
	var run := float(r.get("_cc_run", 0.0)) + dt if e.is_stunned() else 0.0
	r["_cc_run"] = run
	r["boss_cc_t"] = float(r.get("boss_cc_t", 0.0)) + (dt if run > 0.0 else 0.0)
	r["boss_cc_max"] = maxf(float(r.get("boss_cc_max", 0.0)), run)
	var bh := e.health.current
	var lost := maxi(int(r.get("_bh", bh)) - bh, 0)
	r["_bh"] = bh
	r["bmax"] = e.health.max
	var slot := "d_groggy" if e.has_meta(BossFrame.GROGGY) else ("d_check" if BossBreakCheck.checking(e) else "d_other")
	r[slot] = int(r.get(slot, 0)) + lost
	if e.has_meta(BossFrame.GROGGY):
		r["gt"] = float(r.get("gt", 0.0)) + dt
	if p:
		r["dist_sum"] = float(r.get("dist_sum", 0.0)) + p.global_position.distance_to(e.global_position) * dt
		r["dist_t"] = float(r.get("dist_t", 0.0)) + dt
	var br := BossBreak.broken(e)
	if br and not bool(r.get("_broken", false)):  # 무력화가 막 열림
		var at: Array = r.get("_break_at", [])
		at.append(EnemyAttack.now_sec())
		r["_break_at"] = at
		if e.has_meta(BossFrame.GROGGY):
			r["groggy"] = int(r.get("groggy", 0)) + 1
	r["_broken"] = br
	_strike_tally(e, r)
	if e.has_meta(BossSkillBreak.STATS):
		r["_sb"] = e.get_meta(BossSkillBreak.STATS)


## 친 공격 기록 (기록만): 간판 수, 같은 이름 공격을 바로 잇달아 친 수.
static func _strike_tally(e: Enemy, r: Dictionary) -> void:
	var a := e.attack
	if a == null or a.strikes <= int(r.get("_strikes", 0)) or a.last_struck == null:
		return
	r["_strikes"] = a.strikes
	var d := a.last_struck
	var n := d.move_name if d.move_name != "" else String(d.resource_name)
	if d.move_rank == EnemyAttackData.MoveRank.SIGNATURE:
		r["sig"] = int(r.get("sig", 0)) + 1
	if n != "" and n == String(r.get("_last_name", "")):
		r["rep"] = int(r.get("rep", 0)) + 1
	r["_last_name"] = n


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
	var bm := maxf(float(r.get("bmax", 1)), 1.0) / 100.0
	return "[vs-bosscc] %s fight %.1f cc %.1f max %.1f breaks %d groggy %d gap_min %.1f gap_avg %.1f sk %d/%.3f bs %d/%.3f check %d/%d flags %s hurt %d maxhp %d split %.0f/%.0f/%.0f gt %.1f dist %.0f sig %d rep %d" % [hero,
		float(r["boss"]), float(r.get("boss_cc_t", 0.0)), float(r.get("boss_cc_max", 0.0)), at.size(), int(r.get("groggy", 0)),
		gmin, gsum / gaps.size() if not gaps.is_empty() else -1.0, int(sb[0]), float(sb[1]), int(sb[2]), float(sb[3]),
		int(r.get("check_ok", 0)), int(r.get("check_fail", 0)), String(r.get("flags", "0/0")), int(r.get("hurt", 0)), int(r.get("maxhp", 0)),
		int(r.get("d_groggy", 0)) / bm, int(r.get("d_check", 0)) / bm, int(r.get("d_other", 0)) / bm, float(r.get("gt", 0.0)),
		float(r.get("dist_sum", 0.0)) / maxf(float(r.get("dist_t", 0.0)), 0.01), int(r.get("sig", 0)), int(r.get("rep", 0))]
