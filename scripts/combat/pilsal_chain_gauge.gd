class_name PilsalChainGauge
extends RefCounted
## 답 물체의 '붙어서 치는 시간' (구루시마 사슬, 12-22 사용자 "사슬 에너지도 높이고"): 체력 숫자가 아니라 break_seconds초를 쳐야 끊긴다.
## 한 대가 깎는 몫 = 그 피해 ÷ (그 영웅이 연타로 내는 초당 피해 × break_seconds) — 영웅·성장이 달라도 걸리는 시간이 같다.
## 한 대 상한 hit_cap, 그리고 상한만큼 담기는 통이 break_seconds에 한 번 차는 빠르기로만 다시 찬다: 큰 기술 한 방·여러 번 맞는 기술로도
## (1 − hit_cap) × break_seconds초보다 빨리 끊기지 않는다. PilsalAnswerData.break_seconds 0 = 예전 그대로 체력.

const LEFT := &"pilsal_gauge_left"  # 남은 정도 1 → 0 (답 물체 meta, PilsalChainView가 금 가는 단계로)
const POOL := &"pilsal_gauge_pool"
const AT := &"pilsal_gauge_at"
const TING_AT := &"pilsal_gauge_ting"
const NEAR_SINCE := &"pilsal_gauge_near_since"  # 영웅이 먼저 겨눌 거리 안에 든 시각 (dwell)
const FULL := 1000000


static func attach(w: Enemy, d: PilsalAnswerData, p: Player) -> void:
	if d.break_seconds <= 0.0:
		return
	w.health.max = FULL  # 체력으로는 안 끊긴다 (PilsalTargetRules 타 수와 같은 방식)
	w.health.current = FULL
	w.set_meta(LEFT, 1.0)
	w.set_meta(POOL, d.hit_cap)
	w.set_meta(AT, EnemyAttack.now_sec())
	w.health.damaged.connect(_on_hit.bind(weakref(w), d, weakref(p)))


## 대장이 먼저 쓰러져 남은 적을 정리할 때 (BossStaging): 100만 체력이 피해 숫자로 뜨지 않게.
static func before_cleanup(w: Enemy) -> void:
	if w.has_meta(LEFT):
		w.health.current = mini(w.health.current, 1)


## 남은 정도 (1 = 새것, 0 = 끊김). 게이지가 없는 물체면 1.
static func left(w: Node) -> float:
	return float(w.get_meta(LEFT, 1.0)) if w and is_instance_valid(w) else 0.0


static func _on_hit(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int, ref: WeakRef, d: PilsalAnswerData, pref: WeakRef) -> void:
	var w := ref.get_ref() as Enemy
	if w == null or not is_instance_valid(w) or w.health.is_dead():
		return
	var p := pref.get_ref() as Player
	var share := share_of(d, close_enough(d, w, p), p.hero.id if p and p.hero else &"")
	if share <= 0.0:
		w.health.current = maxi(roundi(FULL * float(w.get_meta(LEFT))), 1)  # 멀리서 닿은 것은 안 깎인다
		ting(w)
		return
	var aa := p.get_node_or_null("AutoAttack") as AutoAttack if p else null
	var now := EnemyAttack.now_sec()
	var r := take(float(w.get_meta(LEFT)), float(w.get_meta(POOL)), now - float(w.get_meta(AT)), float(applied) * share, dps(aa.stats() if aa else null), d)
	w.set_meta(LEFT, r.x)
	w.set_meta(POOL, r.y)
	w.set_meta(AT, now)
	if r.x <= 0.001:
		w.health.current = 0  # kill()을 부르지 않는다: 이 신호 뒤에 Health._damage가 스스로 died를 낸다 (부르면 두 번 쓰러져 처치도 둘)
	else:
		w.health.current = maxi(roundi(FULL * r.x), 1)


## 답 창 동안 매 틱 (PilsalTargetRules.tick): 영웅이 답 물체의 aim_first_px 안에 aim_first_dwell초 머물면 먼저 겨눌 표시를 달고, 벗어나면 뗀다.
static func dwell(targets: Array, hero: Vector2, d: PilsalAnswerData, now: float) -> void:
	if d.aim_first_px <= 0.0 or d.aim_first_dwell <= 0.0:
		return
	for x: Variant in targets:
		if not is_instance_valid(x):  # 부서져 지워진 답 물체 (지워진 것은 as로 못 바꾼다)
			continue
		var w := x as Enemy
		if w == null:
			continue
		if w.global_position.distance_to(hero) > d.aim_first_px:
			w.remove_meta(NEAR_SINCE)
			w.remove_meta(RangedAim.AIM_FIRST)
		elif not w.has_meta(NEAR_SINCE):
			w.set_meta(NEAR_SINCE, now)
		elif now - float(w.get_meta(NEAR_SINCE)) >= d.aim_first_dwell:
			w.set_meta(RangedAim.AIM_FIRST, d.aim_first_px)


## 순수: 이 타가 깎는 몫의 배율 — 곁이면 1, 멀면 그 영웅의 far_share (없으면 0 = '팅').
static func share_of(d: PilsalAnswerData, close: bool, hero: StringName) -> float:
	return 1.0 if close else float(d.far_share.get(hero, 0.0))


## 곁에 서서 쳤나 (near_px 0 = 늘).
static func close_enough(d: PilsalAnswerData, w: Node2D, p: Node2D) -> bool:
	return d.near_px <= 0.0 or (p != null and p.global_position.distance_to(w.global_position) <= d.near_px)


## '팅': 회색 획 둘이 튀고, 0.8초에 한 번 '가까이서' 글 (푸는 법을 말하는 창에서만, HintRule).
static func ting(w: Enemy) -> void:
	if GameTime.clock.is_valid():
		return
	var c := w.global_position + Vector2(0, -w.body_radius)
	for s: float in [-1.0, 1.0]:
		var dir := Vector2(s, -1.1).normalized()
		Feedback.vfx_stroke(c + dir * 14.0, c + dir * 46.0, 9.0, 0.16, Color(0.82, 0.82, 0.8, 0.9))
	var now := EnemyAttack.now_sec()
	if now - float(w.get_meta(TING_AT, -INF)) >= 0.8:
		w.set_meta(TING_AT, now)
		if Feedback.instance and Feedback.instance.fx and HintRule.tells_by(w):
			PilsalWhy.word(Feedback.instance.fx, c + Vector2(0, -40), "가까이서", Color(0.92, 0.9, 0.84))


## 순수: 한 대 뒤 (남은 정도, 통에 남은 몫).
static func take(left0: float, pool: float, gap: float, dmg: float, per_sec: float, d: PilsalAnswerData) -> Vector2:
	pool = minf(d.hit_cap, pool + maxf(gap, 0.0) / d.break_seconds)
	var bite := minf(dmg / maxf(per_sec * d.break_seconds, 0.001), pool)
	return Vector2(maxf(left0 - bite, 0.0), pool - bite)


## 순수: 이 영웅이 탭 연타로 내는 초당 피해 (타별 간격 step_gap_mults, 마지막 타 강타 배율). 공격 자료가 없으면 40.
static func dps(a: BasicAttackData) -> float:
	if a == null:
		return 40.0
	var sum := 0.0
	var secs := 0.0
	for i in range(clampi(a.chain_first_step, 1, maxi(a.chain_len, 1)), maxi(a.chain_len, 1) + 1):
		sum += step_damage(a, i)
		secs += (a.melee_interval if a.use_melee else a.ranged_interval) * ComboSteps.at(a.step_gap_mults, i, 1.0)
	return sum / maxf(secs, 0.05)


## 순수: i번째 타의 피해 (근접 = 마지막 타 강타 배율, 원거리 = 타별 탄 수 × 크기 배율, RangedShot.spawn_step과 같게).
static func step_damage(a: BasicAttackData, i: int) -> float:
	if a.use_melee:
		return a.melee_damage * (a.heavy_damage_mult if a.chain_len > 1 and i == a.chain_len else 1.0)
	return a.ranged_damage * maxf(roundf(ComboSteps.at(a.ranged_step_count, i, 1.0)), 1.0) * ComboSteps.at(a.ranged_step_scale, i, 1.0)
