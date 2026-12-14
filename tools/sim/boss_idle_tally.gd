class_name BossIdleTally
extends RefCounted
## 대장 빈 시간 (메인 12-14, 보고용): 판 끝에 한 줄 — [boss-idle] <누구> <우두머리> idle_s= idle_n= max_s= dist_avg= fight_s= chase_s=
##   | by_band near= mid= far= | by_reason ... | stuck <기술>=<초> ... | stuck_mid ...
## '빈 시간' = 칠 수 있는데 예고를 시작하지 않은 틱: 우두머리·영웅 살아 있음, 공격 READY, 쉼(_cooldown)·멈춤(hold_left, 등장·단계 전환) 끝,
##   이어치기 대기 아님, 기절·그로기·넘어짐(is_stunned·reaction.is_down) 아님, 무력화(BossBreak.broken)·셈(BossBreakCheck.checking) 아님,
##   큰 박자 잠금(BossBigBeat.LOCK) 아님, 따라붙는 내닫기(BossChaseDash) 중 아님 (그 시간은 chase_s로 따로).
## 이유 (EnemyAttackPhase.may_start 차례, 읽기만 — 상태를 바꾸는 문 big_defer·hush_hold는 부르지 않는다):
##   range_none   고른 수가 안 닿고, 지금 거리에서 닿는 수가 목록에 하나도 없다 (사거리 틈)
##   range_reuse  닿는 수가 있지만 모두 다시 쓰기 기다림 (reuse_after)
##   range_kind   닿는 준비된 수가 있지만 모두 바로 전과 같은 종류 (같은 종류 연속 금지)
##   range_pick   닿는 준비된 다른 종류 수가 있는데 고른 수가 안 닿는다 (고른 때와 거리가 달라짐 — 다시 고르면 풀림)
##   screen       닿지만 start_check 거짓 (화면 밖·무리 예고 상한)
##   cap          닿지만 동시 예고 상한 (active_windups + 예약)
##   gate         그 밖의 문 (북 박자·큰 한 방 숨죽임·미루기·적장 간격·일제 박자·첫 띠·뛰기 상한·사격 금지)
## 거리 띠: near < 220, mid 220~850, far > 850 px. 한 번 이어진 빈 시간이 0.5초 이상이면 idle_n에 센다.

const NEAR := 220.0
const FAR := 850.0
const MIN_EP := 0.5
const REASONS := ["range_none", "range_reuse", "range_kind", "range_pick", "screen", "cap", "gate"]

var boss_name := ""
var fight_s := 0.0
var idle_s := 0.0
var idle_n := 0
var max_s := 0.0
var chase_s := 0.0
var bands := {"near": 0.0, "mid": 0.0, "far": 0.0}
var reasons := {}
var stuck := {}  # 안 닿아 기다린(range_*) 고른 수 → 초
var stuck_mid := {}  # 그 가운데 mid 띠
var _dist_sum := 0.0
var _run := 0.0
var _e: Enemy


static func band_of(d: float) -> String:
	return "near" if d < NEAR else ("mid" if d <= FAR else "far")


## 칠 수 있는 상태인가 (위 정의). 따라붙는 내닫기 중은 거짓.
static func is_free(e: Enemy, p: Player) -> bool:
	if p == null or p.is_dead() or e.health.is_dead():
		return false
	var a := e.attack
	if a.state != EnemyAttack.State.READY or a._cooldown > 0.0 or a.hold_left > 0.0 or a.is_chaining():
		return false
	if e.is_stunned() or (e.reaction and e.reaction.is_down()):
		return false
	return not (BossBreak.broken(e) or BossBreakCheck.checking(e) or a.has_meta(BossBigBeat.LOCK) or chasing(e))


static func chasing(e: Enemy) -> bool:
	var cd: Variant = e.get_meta(BossChaseDash.META) if e.has_meta(BossChaseDash.META) else null
	return cd != null and is_instance_valid(cd) and (cd as BossChaseDash).busy()


## 이 수의 걸어 들어가기 몫 (EnemyAttack._walkup과 같은 규칙, 수마다).
static func walkup_for(a: EnemyAttack, d: EnemyAttackData) -> float:
	if d.kind == EnemyAttackData.Kind.SHOOT or (d.kind == EnemyAttackData.Kind.SLAM and not a.walkup_slam):
		return 0.0
	return a.walkup_bonus


static func reason(e: Enemy, p: Player) -> String:
	var a := e.attack
	var dist := e.global_position.distance_to(p.global_position)
	if dist > a.data.trigger_range + a._walkup():
		return _range_reason(a, dist)
	if a.start_check.is_valid() and not bool(a.start_check.call(e.global_position)):
		return "screen"
	if not a.data.bypass_cap and not a.data.volley and EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
		return "cap"
	return "gate"


static func _range_reason(a: EnemyAttack, dist: float) -> String:
	var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	var reach: Array = list.filter(func(d: EnemyAttackData) -> bool:
		return dist >= d.min_range and dist <= d.trigger_range + walkup_for(a, d))
	if reach.is_empty():
		return "range_none"
	var ready: Array = reach.filter(func(d: EnemyAttackData) -> bool: return BossPatternPicker._ready(d, a.used_at, a.age))
	if ready.is_empty():
		return "range_reuse"
	var last_k := a.last_kind % 100 if a.last_kind >= 0 else -1
	if ready.all(func(d: EnemyAttackData) -> bool: return int(d.kind) == last_k):
		return "range_kind"
	return "range_pick"


## 틱마다 (시뮬). hero가 없으면 우두머리의 target.
func tick(e: Enemy, dt: float, hero: Player = null) -> void:
	if e == null or not is_instance_valid(e) or e.attack == null:
		return
	if e != _e:
		_e = e
		_end_run()
		if boss_name == "" and e.data:
			boss_name = e.data.resource_path.get_file().get_basename() if e.data.resource_path != "" else String(e.data.id)
	var p: Player = hero if hero else MetaRef.valid(e.target) as Player
	fight_s += dt
	if p and not p.is_dead() and e.attack.state == EnemyAttack.State.READY and chasing(e):
		chase_s += dt
	if not is_free(e, p):
		_end_run()
		return
	var dist := e.global_position.distance_to(p.global_position)
	idle_s += dt
	_run += dt
	_dist_sum += dist * dt
	var band := band_of(dist)
	bands[band] += dt
	var r := reason(e, p)
	reasons[r] = float(reasons.get(r, 0.0)) + dt
	if r.begins_with("range"):
		var k := BossMoveTally.key_of(e.attack.data)
		stuck[k] = float(stuck.get(k, 0.0)) + dt
		if band == "mid":
			stuck_mid[k] = float(stuck_mid.get(k, 0.0)) + dt


func _end_run() -> void:
	if _run >= MIN_EP:
		idle_n += 1
	max_s = maxf(max_s, _run)
	_run = 0.0


## 판 끝 요약 (이어지던 빈 시간도 닫는다).
func summary() -> Dictionary:
	_end_run()
	return {"idle_s": idle_s, "idle_n": idle_n, "max_s": max_s, "fight_s": fight_s, "chase_s": chase_s,
		"dist_avg": _dist_sum / idle_s if idle_s > 0.0 else 0.0, "bands": bands.duplicate(), "reasons": reasons.duplicate(),
		"stuck": stuck.duplicate(), "stuck_mid": stuck_mid.duplicate()}


static func _kv(d: Dictionary, keys: Array = []) -> String:
	var parts: Array[String] = []
	var ks: Array = keys if not keys.is_empty() else d.keys()
	if keys.is_empty():
		ks.sort_custom(func(x: Variant, y: Variant) -> bool: return float(d[x]) > float(d[y]))
	for k: Variant in ks:
		parts.append("%s=%.2f" % [k, float(d.get(k, 0.0))])
	return " ".join(parts)


## 한 줄의 칸들 (머리 없이 — 시뮬 스위트가 씨앗을 붙여 찍는다).
func fields() -> String:
	var s := summary()
	return "idle_s=%.2f idle_n=%d max_s=%.2f dist_avg=%.0f fight_s=%.1f chase_s=%.2f | by_band %s | by_reason %s | stuck %s | stuck_mid %s" % [
		s["idle_s"], s["idle_n"], s["max_s"], s["dist_avg"], s["fight_s"], s["chase_s"], _kv(bands, ["near", "mid", "far"]),
		_kv(reasons, REASONS), _kv(stuck), _kv(stuck_mid)]


func line(who: String) -> String:
	if fight_s <= 0.0:
		return ""
	return "[boss-idle] %s %s %s" % [who if who != "" else "-", boss_name if boss_name != "" else "-", fields()]
