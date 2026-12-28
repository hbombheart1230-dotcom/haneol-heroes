class_name DodgeBuild
extends RefCounted
## 피할 틈 기준표 데이터 꾸리기: 게임(StageApply.difficulty·EnemySpawner.spawn_elite)·SimBuild와 같은 길로
## 우두머리·중장·정예 데이터 사본을 만들고, 체력 구간별 공격 목록 (단계 BossPhases, 광폭 BossFrenzy.tuned_for의 순수 부분 + 거인)을 낸다.
## 무작위 기술 뽑기 씨앗은 SEED 하나로 고정 (어려움·지옥 뽑기는 판마다 다르다 — 표는 한 씨앗 기준).

const SEED := 1
const CURVE := "res://data/difficulty/curve.tres"
## 광폭 문턱 평균 (FrenzyRoll 10~50%): 위는 광폭 전, 아래는 광폭 뒤 체력 구간.
const FRENZY_LINE := 0.3
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]

static var _heroes: Array = []


static func heroes() -> Array:
	if _heroes.is_empty():
		for id in HEROES:
			_heroes.append(load("res://data/heroes/%s.tres" % id) as HeroData)
	return _heroes


static func stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


## 이 무대를 캠페인에 가진 영웅 (주인).
static func home_of(sid: StringName) -> HeroData:
	for h: HeroData in heroes():
		if h.campaign and h.campaign.has(sid):
			return h
	return null


## 지도 칸 (RunPick.step_of): 무대가 든 캠페인의 몇 번째 칸.
static func step_of(sid: StringName) -> int:
	return RunPick.step_of(heroes(), sid)


## 똑똑함 단계 (SmartsLadder.smarts): 보통 0, 위는 지도 칸 + 난이도 덤.
static func smarts(sid: StringName, diff: int, expedition: bool) -> int:
	var l := SmartsLadder.get_default()
	return l.smarts(diff, step_of(sid), expedition) if l else diff


static func tier(sid: StringName, expedition: bool) -> int:
	var l := SmartsLadder.get_default()
	return l.tier(step_of(sid), expedition) if l else step_of(sid)


## 우두머리 사본 (StageApply.difficulty와 같은 차례).
static func boss(st: StageTheme, hero: HeroData, diff: int) -> EnemyData:
	var away := hero.campaign == null or not hero.campaign.has(st.id)
	var b := BossModePick.apply(st.boss)
	b = BossDraw.apply(BossHpScale.for_hero(b, hero), SEED, -1, smarts(st.id, diff, away), diff)
	b = BossLevels.apply(b, diff)
	b = BossSpeed.apply(b)
	var curve := load(CURVE) as DifficultyCurve
	return StatBands.scaled(curve.scaled(b, tier(st.id, away)), st.id, diff)


## 중장 (boss_feel 있음)·정예 사본 (StageApply elite_scaler / data_scaler + spawn_elite 뽑기·띠).
static func commander(e: EnemyData, st: StageTheme, hero: HeroData, diff: int) -> EnemyData:
	var away := hero.campaign == null or not hero.campaign.has(st.id)
	var curve := load(CURVE) as DifficultyCurve
	var t := tier(st.id, away)
	if e.boss_feel == null:
		return StatBands.scaled(curve.scaled(e, t), st.id, diff)
	var ed := StatBands.scaled(curve.scaled(BossHpScale.for_hero(e, hero), t), st.id, diff)
	if ed.boss_feel and ed.boss_feel.draw_pool and not ed.is_boss:
		ed = BossDraw.apply(ed, SEED ^ hash(String(ed.id)), -1, smarts(st.id, diff, away), diff)
		ed = StatBands.scaled(ed, st.id, diff, true)
	return ed


## 무대의 중장·정예 원본 (st.elite, 물결 정예 무리·정예/중장 적, 대형 정예, 단계 부름 중장, 손님). id로 한 번씩.
static func commanders(st: StageTheme) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	var seen := {}
	var cand: Array = [st.elite]
	if st.waves:
		for w: WaveData in st.waves.waves:
			cand.append_array(w.elite_group)
			cand.append_array(w.enemies)
			for f: FormationData in w.formations:
				cand.append(f.member)
		cand.append_array(StageGuests.candidates(st.waves))
	if st.boss:
		for ph: BossPhaseData in st.boss.phases:
			if ph:
				cand.append_array(ph.summon)
	for c in cand:
		var e := c as EnemyData
		if e == null or e.is_boss or seen.has(e.id) or not (e.is_elite or e.boss_feel != null):
			continue
		seen[e.id] = true
		out.append(e)
	return out


## 적장 공격 목록 (CommanderKit.shape: 두 속도·피한 자리 이어치기). 중장은 첫 단계만 (단계는 아래 phase_lists가 본다).
static func commander_list(e: EnemyData, list: Array, diff: int = -1) -> Array:
	var t := CommanderKit.Tier.MID if e.boss_feel else (CommanderKit.Tier.ELITE if e.is_elite else CommanderKit.Tier.NONE)
	var d := CommanderKit.data()
	if t == CommanderKit.Tier.NONE or not (d.two_speed_on or d.read_on):
		return list
	return CommanderKit.shape(list, t, d, diff)


## 체력 구간별 공격 목록: [{lo, hi, list}] (BossPhases: 단계 문턱, 빈 단계는 앞 목록, 단계 쿨 배율).
static func phase_lists(e: EnemyData) -> Array:
	var base: Array = []
	base.append_array(e.patterns)
	if base.is_empty() and e.attack:
		base.append(e.attack)
	var marks: Array = [{"hp": 1.0, "list": base}]
	var phs: Array = []
	for ph: BossPhaseData in e.phases:
		if ph:
			phs.append(ph)
	phs.sort_custom(func(x: BossPhaseData, y: BossPhaseData) -> bool: return x.hp_frac > y.hp_frac)
	var last: Array = base
	for ph: BossPhaseData in phs:
		var own: Array = last
		if not ph.patterns.is_empty():
			own = []
			own.append_array(ph.patterns)
		last = own
		marks.append({"hp": ph.hp_frac, "list": BossPhases.scaled_patterns(own, ph.cooldown_mult)})
	var out: Array = []
	for i in marks.size():
		var hi: float = marks[i]["hp"]
		var lo: float = marks[i + 1]["hp"] if i + 1 < marks.size() else 0.0
		out.append({"lo": lo, "hi": hi, "list": marks[i]["list"]})
	return out


## 체력 구간 [lo, hi]만 남긴 구간별 목록 (넓이 = 그 구간 몫). post = 광폭 뒤 목록으로.
## tune: 제안 시험 (DodgeTune.apply_list, 광폭 전 목록에 걸고 광폭 뒤는 그 사본에서).
static func span_lists(e: EnemyData, lo: float, hi: float, post: bool, diff: int, tune: Dictionary = {}) -> Array:
	var out: Array = []
	for p in phase_lists(e):
		var a := maxf(float(p["lo"]), lo)
		var b := minf(float(p["hi"]), hi)
		if b - a <= 0.001:
			continue
		var list := DodgeTune.apply_list(e, p["list"], tune)
		out.append({"span": b - a, "list": frenzy_list(e, list, diff) if post else list})
	return out


## 광폭 뒤 목록 (BossFrenzy.tuned_for의 순수 부분): 광폭 뒤 빠르기(BossSpeedAfter) 또는 틀 쿨 배율, 틀 없으면 광폭 자료,
## 거인 변신이면 넓이·예고 + 발 구르기.
static func frenzy_list(e: EnemyData, list: Array, diff: int) -> Array:
	var feel := e.boss_feel
	if feel == null or feel.frenzy == null:
		return list
	var after := BossSpeedAfter.active()
	if after:
		list = BossSpeedAfter.list_for(list, diff)
	if feel.frame:
		var m := 1.0 if after else feel.frame.frenzy_cooldown_mult
		if m != 1.0:
			list = AttackWaits.list(list, m, m)
	else:
		list = BossFrenzy.tune(list, BossSpeedAfter.speed_free(feel.frenzy) if after else feel.frenzy, diff)
	list = BossFrenzySkill.swapped(list, e, diff)  # 시마즈: 어깨 밀어 돌진 → 십자 베기
	var g := feel.giant_form
	if g:
		var out: Array = []
		for x in list:
			out.append(GiantForm.scaled(x as EnemyAttackData, g.reach_mult, g.windup_add))
		if g.stomp:
			out.append(g.stomp)
		list = out
	return list


## 우두머리가 다가오나 (서 있는 거인·배 위 대장은 아님).
static func mobile(e: EnemyData) -> bool:
	return e.move_speed > 1.0 or (e.boss_feel != null and e.boss_feel.chase_speed > 1.0)


## 영웅이 서서 싸우는 거리 (중심 사이 px): 근접은 칼 닿는 거리 0.75 (몸 둘레보다 안으로는 못 감), 원거리(세종)는 사거리 0.6.
static func stand(hero: HeroData, e: EnemyData) -> float:
	var at := hero.attack
	var body := e.body_radius + 36.0
	if at.use_melee:
		return clampf(at.melee_range * 0.75, body, maxf(at.melee_range, body))
	return maxf(at.ranged_range * 0.6, body)
