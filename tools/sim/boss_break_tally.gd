class_name BossBreakTally
extends RefCounted
## 자동 플레이 (game_autopilot) 우두머리 묶임·무력화 기록: 기절·무력화로 묶인 시간 합·최장 연속 (핀 고정 점검 12-10),
## 무력화 수·그로기 수·무력화 사이 틈, 기술/평타가 깎은 게이지 몫 (기술 무력화 12-13, BossSkillBreak.STATS).
## 필살 앞 셈 성공·실패 (BossBreakCheck.OK/FAIL), 꺾은 군기 수, 우두머리 싸움 동안 영웅이 잃은 체력 (12-13 무력화 막대·깃발 A).
## 결과 줄: [vs-bosscc] <영웅> fight <초> cc <초> max <초> breaks <n> groggy <n> gap_min <초> gap_avg <초> sk <맞음>/<몫> bs <맞음>/<몫>
##   check <성공>/<실패> flags <꺾음>/<세움> hurt <잃은 체력> maxhp <최대 체력>
##   split <그로기 중 깎은 우두머리 체력 %>/<셈 중 %>/<그 밖 %> gt <그로기 초> dist <평균 거리> (사임당 싸움 길이 나눔, 12-13)
##   sig <간판 수> rep <같은 수 연속> tops <고른 수 합> (대장 4기술 12-13) ans <필살 답 성공>/<실패> (12-22)
##   mom <기세로 열린 휘청 수> (12-23: 기세는 그로기가 아니라 짧은 휘청 — BossMomentum.COUNT. 그로기 수 − 답 성공 = 답 밖 그로기)


## 물리 틱 하나 (우두머리 e, 틱 길이 dt): r에 쌓는다.
static func tick(e: Enemy, r: Dictionary, dt: float, p: Player = null) -> void:
	BossPressureTally.tick(e, r, dt, p)  # 압박 셈 [vs-press] (12-16 샌드백 연구)
	if p and p.health:
		var hp := p.health.current
		var last := int(r.get("_hp", hp))
		r["hurt"] = int(r.get("hurt", 0)) + maxi(last - hp, 0)
		r["_hp"] = hp
		r["maxhp"] = p.health.max
	r["check_ok"] = int(e.get_meta(BossBreakCheck.OK, 0))
	r["check_fail"] = int(e.get_meta(BossBreakCheck.FAIL, 0))
	r["flags"] = "%d/%d" % [int(e.get_meta(BossFlag.BROKEN, 0)), int(e.get_meta(BossFlag.PLANTED, 0))]
	r["mom"] = int(e.get_meta(BossMomentum.COUNT, 0))
	var bigs := int(e.get_meta(BossPilsalAnswer.BIGS, 0))  # 답 창이 선 큰 필살 (12-23 "필살 늘려"): 광폭 전/광폭 중으로 나눠 센다
	if bigs > int(r.get("_bigs", 0)):
		var k := "big_frz" if BossFrenzy.on(e) else "big_pre"
		r[k] = int(r.get(k, 0)) + bigs - int(r.get("_bigs", 0))
	r["_bigs"] = bigs
	r["pil"] = "%d/%d/%d/%d" % [int(r.get("big_pre", 0)), int(r.get("big_frz", 0)), int(e.get_meta(BossPilsalAnswer.SMALLS, 0)), int(e.get_meta(BossBigBeat.COUNT, 0))]
	PilsalWaitTally.tick(e, r, dt)  # 걸린 필살이 왜 안 열리나 [vs-pilwait]
	FlagCountTally.tick(e, r, p)  # 와키 군기 수 [flags]
	FarIdleTally.tick(e, r, dt, p)  # 제자리 대장이 먼 영웅에게 한 일 [vs-far]
	r["ans"] = "%d/%d" % [int(e.get_meta(BossPilsalAnswer.OK, 0)), int(e.get_meta(BossPilsalAnswer.FAIL, 0))]  # 필살 답 성공/실패 (12-22 태풍 막이 견주기)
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
	if e.has_meta(BossSkillBreak.STATS):
		r["_sb"] = e.get_meta(BossSkillBreak.STATS)
	_moves(e, r)


## 고른 수 (대장 4기술 12-13): 바탕 묶음에서 고른 수가 실제로 칠 때마다 (예고가 끊겨 READY로 돌아간 것은 빼고) — 간판(move_rank SIGNATURE) 수, 같은 수 연속, 고른 수 합.
## 이어치기(follow_up)는 묶음에 없으니 세지 않는다.
static func _moves(e: Enemy, r: Dictionary) -> void:
	var a := e.attack
	var prev: EnemyAttackData = r.get("_wd")
	var now: EnemyAttackData = a.data if a != null and a.state == EnemyAttack.State.WINDUP else null
	if prev != null and now != prev and a != null and a.state != EnemyAttack.State.READY and a.patterns.has(prev):
		r["tops"] = int(r.get("tops", 0)) + 1
		if prev == r.get("_last_top"):
			r["rep"] = int(r.get("rep", 0)) + 1
		r["_last_top"] = prev
		if prev.move_rank == EnemyAttackData.MoveRank.SIGNATURE:
			r["sig"] = int(r.get("sig", 0)) + 1
	r["_wd"] = now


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
	return "[vs-bosscc] %s fight %.1f cc %.1f max %.1f breaks %d groggy %d gap_min %.1f gap_avg %.1f sk %d/%.3f bs %d/%.3f check %d/%d flags %s hurt %d maxhp %d split %.0f/%.0f/%.0f gt %.1f dist %.0f sig %d rep %d tops %d ans %s mom %d pil %s" % [hero,
		float(r["boss"]), float(r.get("boss_cc_t", 0.0)), float(r.get("boss_cc_max", 0.0)), at.size(), int(r.get("groggy", 0)),
		gmin, gsum / gaps.size() if not gaps.is_empty() else -1.0, int(sb[0]), float(sb[1]), int(sb[2]), float(sb[3]),
		int(r.get("check_ok", 0)), int(r.get("check_fail", 0)), String(r.get("flags", "0/0")), int(r.get("hurt", 0)), int(r.get("maxhp", 0)),
		int(r.get("d_groggy", 0)) / bm, int(r.get("d_check", 0)) / bm, int(r.get("d_other", 0)) / bm, float(r.get("gt", 0.0)),
		float(r.get("dist_sum", 0.0)) / maxf(float(r.get("dist_t", 0.0)), 0.01), int(r.get("sig", 0)), int(r.get("rep", 0)), int(r.get("tops", 0)), String(r.get("ans", "0/0")), int(r.get("mom", 0)), String(r.get("pil", "0/0/0/0"))] + "\n" + PilsalWaitTally.line(hero, r) + "\n" + BossPressureTally.line(hero, r) + FarIdleTally.line(hero, r)
