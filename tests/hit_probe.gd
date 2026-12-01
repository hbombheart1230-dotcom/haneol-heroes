class_name HitProbe
extends RefCounted
## 탐침 (probe/big-hits-miss50 가지에만, 합치지 않음 — 메인 2026-12-02): miss50 판에서 짐작 ㄱ·ㄴ·ㄷ을 가린다.
##   ㄱ 판 안 회복 합과 출처 (물결 깸·경지 오름·깨지는 것)
##   ㄴ 막기(PlayerGuard)·버팀(swing_guard)이 막거나 줄인 큰 한 방
##   ㄷ 놓침이 어떤 공격에 몰렸나 (적 id·종류별 놓친 예고 / 본 예고)
## 큰 한 방 = 받기 전 피해가 최대 체력 25% 이상. HH_HIT_PROBE=1일 때만 센다.

static var on: bool = OS.get_environment("HH_HIT_PROBE") == "1"
## 비교 판 스위치 (메인 2026-12-02, 탐침 가지에만): HH_LEVEL_HEAL=경지 오름 회복 비율, HH_BIG_CD_MULT=큰 공격 쉬는 시간 배율.
static var big_cd_mult: float = float(OS.get_environment("HH_BIG_CD_MULT")) if OS.get_environment("HH_BIG_CD_MULT") != "" else 1.0


static func apply_env() -> void:
	var wh := OS.get_environment("HH_WAVE_HEAL")  # 그 전장들만 물결 깸 회복 (HH_WAVE_HEAL_STAGES=만주_id-초충도_id)
	if wh != "" and LadderRun.STAGE in OS.get_environment("HH_WAVE_HEAL_STAGES").split("-"):
		(load("res://data/stages/%s.tres" % LadderRun.STAGE) as StageTheme).waves.wave_clear_heal = float(wh)
	if OS.get_environment("HH_BIG_HIT_OFF") == "1":  # 큰 한 방 끔 (BigHit.DATA와 같은 캐시 사본)
		(load("res://data/combat/big_hit.tres") as BigHitData).min_damage = 1 << 30
	if OS.get_environment("HH_CC_OFF") == "1":  # 무력화 끔: 무력화 고침 전 값으로 (예고 중에도 멈춤·기절 그대로·거듭 짧아짐 없음)
		var ai := Enemy.ai_data()
		ai.boss_windup_keeps_going = false
		ai.boss_freeze_scale = 1.0
		ai.mid_freeze_scale = 1.0
		ai.boss_cc_scale = 1.0
		ai.cc_dr_step = 1.0
		ai.boss_cc_to_poise = 0.0
	if OS.get_environment("HH_LEVEL_HEAL") != "":
		(load("res://data/runs/level_rules.tres") as LevelRules).level_heal = float(OS.get_environment("HH_LEVEL_HEAL"))


## 큰 공격(큰 한 방이 걸리는 적의 배율 전 피해 문턱 이상) 뒤 쉬는 시간 배율.
static func cd_mult(a: EnemyAttack) -> float:
	if big_cd_mult == 1.0 or not a.hit_damage.is_valid() or a.data == null:
		return 1.0
	var who := OS.get_environment("HH_BIG_CD_WHO")  # 그 적 id만 (예: cc_frog = 초충도 우두머리)
	if who != "" and not cur.begins_with(who + " "):
		return 1.0
	return big_cd_mult if int(a.data.get_meta(&"damage_base", a.data.damage)) >= BigHit.DATA.min_damage and a.data.kind != EnemyAttackData.Kind.SHOOT else 1.0
## 지금 치는 적 (Enemy._physics_process가 attack.tick 앞에 넣는다).
static var cur: String = ""
static var hits := {}  # 이름 → {n, big, frac_sum, frac_max, blocked, swing}
static var heals := {}  # 출처 → 합
static var seen := {}  # 이름 → [본 예고, 놓친 예고]
## 회피 기록 (매화 비교 판): 마지막 회피가 큰 한 방 대상 공격이었나, 그 시각.
static var evade_big: bool = false
static var evade_at: float = -99.0
## 매화 마지막 회복 시각 (쉬는 시간 비교 판).
static var plum_at: float = -99.0


static func is_big(a: EnemyAttack) -> bool:
	return a != null and a.hit_damage.is_valid() and a.data != null and a.data.kind != EnemyAttackData.Kind.SHOOT 		and int(a.data.get_meta(&"damage_base", a.data.damage)) >= BigHit.DATA.min_damage


static func evaded(big: bool) -> void:
	evade_big = big
	evade_at = EnemyAttack.now_sec()


## 매화 회복량 (비교 판 스위치): HH_PLUM_HEAL 기본·HH_PLUM_CARD 패 한 장 몫·HH_PLUM_CD 쉬는 시간·HH_PLUM_BIG_ONLY 큰 공격 회피 뒤만.
static func plum_amount(heal: int) -> int:
	var cards := maxi(roundi((heal - 10) / 8.0), 0)
	var base := int(OS.get_environment("HH_PLUM_HEAL")) if OS.get_environment("HH_PLUM_HEAL") != "" else 10
	var card := int(OS.get_environment("HH_PLUM_CARD")) if OS.get_environment("HH_PLUM_CARD") != "" else 8
	var now := EnemyAttack.now_sec()
	if OS.get_environment("HH_PLUM_BIG_ONLY") == "1" and not (evade_big and now >= evade_at and now - evade_at <= 1.2):
		return 0
	var cd := float(OS.get_environment("HH_PLUM_CD")) if OS.get_environment("HH_PLUM_CD") != "" else 0.0
	if cd > 0.0 and now >= plum_at and now - plum_at < cd:  # 판마다 시계가 다시 시작하면 (now < plum_at) 막지 않음
		return 0
	plum_at = now
	return base + card * cards
static var killers := {}  # 마지막 한 방 "이름 %" → 수
## 영웅 쪽 원인 (사임당 가리기): 지금 치는 기술 (풀벌레·화폭, 없으면 다른 것).
static var src: String = ""
static var windups := {}  # 적 등급 → [시작, 끊김]
static var cuts := {}  # 끊은 원인 → 수
static var stun_s := {}  # 기절 원인 → 초 합


static func tier_of(e: Enemy) -> String:
	if e == null or e.data == null:
		return "?"
	return "boss" if e.data.is_boss else ("mid" if e.data.boss_feel else ("elite" if e.data.is_elite else "minion"))


static func windup_started(e: Enemy) -> void:
	if on:
		var w: Array = windups.get_or_add(tier_of(e), [0, 0])
		w[0] += 1


static func windup_cut(e: Enemy) -> void:
	if on:
		var w: Array = windups.get_or_add(tier_of(e), [0, 0])
		w[1] += 1
		var k := (src if src != "" else "other") + " " + tier_of(e)
		cuts[k] = int(cuts.get(k, 0)) + 1


static func stunned(e: Enemy, seconds: float) -> void:
	if on and seconds > 0.0:
		var k := (src if src != "" else "other") + " " + tier_of(e)
		stun_s[k] = float(stun_s.get(k, 0.0)) + seconds


static func took(raw: int, applied: int, max_hp: int, how: String, dead: bool = false) -> void:
	if not on:
		return
	var k := cur if cur != "" else "other"
	if dead:
		var kk := "%s %d%%" % [k, roundi(100.0 * applied / maxf(max_hp, 1))]
		killers[kk] = int(killers.get(kk, 0)) + 1
	var h: Dictionary = hits.get_or_add(k, {"n": 0, "big": 0, "frac_sum": 0.0, "frac_max": 0.0, "blocked": 0, "swing": 0})
	var f := float(raw) / maxf(max_hp, 1)
	h["n"] += 1
	h["frac_sum"] += float(applied) / maxf(max_hp, 1)
	h["frac_max"] = maxf(h["frac_max"], f)
	if f >= 0.25:
		h["big"] += 1
		if how == "block":
			h["blocked"] += 1
		elif how == "swing":
			h["swing"] += 1


static func heal(src: String, n: int) -> void:
	if on and n > 0:
		heals[src] = int(heals.get(src, 0)) + n


static func decide(who: String, missed: bool) -> void:
	if not on:
		return
	var s: Array = seen.get_or_add(who, [0, 0])
	s[0] += 1
	s[1] += 1 if missed else 0


## 한 놓침 점의 판들을 합쳐 보고하고 비운다.
static func report(tag: String, runs: int) -> void:
	if not on:
		return
	var big_total := 0
	var big_blocked := 0
	var big_swing := 0
	var rows: PackedStringArray = []
	for k in hits:
		var h: Dictionary = hits[k]
		big_total += h["big"]
		big_blocked += h["blocked"]
		big_swing += h["swing"]
		if h["big"] > 0 or h["frac_sum"] >= 0.3 * runs:
			rows.append("%s n%d big%d max%.0f%% sum%.0f%%" % [k, h["n"], h["big"], h["frac_max"] * 100.0, h["frac_sum"] * 100.0 / runs])
	print("[hit-probe] %s per run: big hits %.1f (blocked %.1f, swing %.1f) | %s" % [tag, float(big_total) / runs,
		float(big_blocked) / runs, float(big_swing) / runs, "; ".join(rows)])
	var hs: PackedStringArray = []
	for k in heals:
		hs.append("%s %d" % [k, int(heals[k]) / runs])
	print("[hit-probe] %s heals per run: %s" % [tag, ", ".join(hs)])
	var ms: PackedStringArray = []
	for k in seen:
		var s: Array = seen[k]
		if s[1] > 0:
			ms.append("%s %d/%d" % [k, s[1], s[0]])
	print("[hit-probe] %s missed/seen telegraphs: %s" % [tag, ", ".join(ms)])
	var ks: PackedStringArray = []
	for k in killers:
		ks.append("%s ×%d" % [k, killers[k]])
	print("[hit-probe] %s killing blows: %s" % [tag, ", ".join(ks)])
	killers.clear()
	var ws: PackedStringArray = []
	for k in windups:
		ws.append("%s %d/%d" % [k, windups[k][1], windups[k][0]])
	var cs: PackedStringArray = []
	for k in cuts:
		cs.append("%s %d" % [k, cuts[k]])
	var ss: PackedStringArray = []
	for k in stun_s:
		ss.append("%s %.1fs" % [k, float(stun_s[k]) / runs])
	print("[hit-probe] %s windups cut/started (all runs): %s | cut by: %s | stun per run: %s" % [tag, ", ".join(ws), ", ".join(cs), ", ".join(ss)])
	windups.clear()
	cuts.clear()
	stun_s.clear()
	hits.clear()
	heals.clear()
	seen.clear()
