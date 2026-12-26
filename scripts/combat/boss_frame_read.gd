class_name BossFrameRead
extends RefCounted
## 보스 틀 우두머리의 '내닫기 읽기'와 늦게 치기 (BossFrameData.read_*, EnemyAttackData.late_hold — 12-09 적장 위협 분석 1·2번, 보통부터).
##   내닫기 읽기: 이어치기 다음 타(필살 사슬 포함)를 겨누기 시작할 때 영웅이 read_window초 안에 내닫았으면, 내닫기 끝 자리를 다시 겨누고
##     예고를 '영웅 무적(내닫기·회피 무적)이 끝나는 때 + read_slack'에 맞춰 줄인다 (read_min_windup 밑으로는 안, 데이터 예고보다 늘이지 않음).
##     내닫기 하나로 사슬 전체가 풀리던 것 (내닫기한 공격 맞힘 0.5~1.4%, 필살 40% 이상 맞음 253번 중 5번).
##   늦게 치기: 자기 첫 타(이어치기 다음 타·사격 아님)는 데이터 late_hold만큼 다 찬 예고를 쥐고 있다 친다 (큰 수 속임).
## 틀이 없으면 아무것도 안 함 — 다른 우두머리는 그대로. EnemyActions.on_windup이 예고를 여는 모든 길에서 부른다.


## 재기 가지 전용 (합치지 않음, 12-26): 당김의 바닥 (초, HH_PULL_FLOOR, 0 = 끔). 적힌 예고보다 길게는 안 한다.
const PULLED := &"probe_pulled"  # 공격 meta: [예고 번호, 당기기 전 예고]
static var PULL_FLOOR: float = float(OS.get_environment("HH_PULL_FLOOR"))
static var PULL_ONLY: String = OS.get_environment("HH_PULL_ONLY")  # 이 이름의 기술에만 (비우면 모두)


## 순수: 이 기술에 올릴 바닥 (0 = 그대로).
static func floor_for(move: String, only: String, floor_s: float) -> float:
	return floor_s if only == "" or move == only else 0.0


## 순수: 올린 바닥.
static func raised(lo: float, windup: float, floor_s: float) -> float:
	return maxf(lo, minf(floor_s, windup))


## 예고 시작 (표시·함께 터질 띠를 깔기 전에): 내닫기 읽기.
static func aim(e: Enemy) -> void:
	var f := BossFrame.of(e)
	var a := e.attack if f else null
	if a == null or a.data == null or not a._chain_hit or a.is_shoot() or a.data.strike_at_self or BossPilsalDodge.last(e, a.data) or BossFrenzySkill.is_move(a.data):
		return  # 광폭 새 기술은 적힌 예고 그대로. 필살 마지막 칼은 예고를 줄이지 않고 늦게 다시 겨눈다 (reaim)
	if keeps_tell(a.data, e.difficulty_mode):
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or f.read_window <= 0.0 or not p.dashed_within(f.read_window):
		return
	var lo := maxf(f.read_min_windup, f.chain_min_tell) if a.data.frame_hp_frac > 0.0 else f.read_min_windup  # 몫 피해 다음 타는 예고 바닥 더 길게
	lo = raised(lo, a._timer, floor_for(a.data.move_name, PULL_ONLY, PULL_FLOOR))
	lo = own_floor(a.data, e.difficulty_mode, lo, a._timer)
	var w := read_windup(a._timer, invuln_left(p), f, lo)
	if f.read_land_slack > 0.0:  # 착지 맞춤 ('빠름'): 무적 끝 + read_land_slack초에 내닫기 끝 자리
		w = land_windup(invuln_left(p), f, lo)  # 몫 피해 수는 착지 맞춤에서도 chain_min_tell 바닥 (12-16 메인 승인: 3연 베기 2타 0.18초)
	a.set_meta(PULLED, [a.windup_serial, a._timer])  # 재기용: 당기기 전 예고 (BotPull)
	a._timer = w
	a._windup_total = w
	var end := dash_end(p)
	a.target_point = end
	if a.data.kind != EnemyAttackData.Kind.SHOCKWAVE:  # 충격파는 제 자리 그대로 (aim_origin이 몸을 따라감)
		var to_p := end - a.aim_origin
		if to_p.length_squared() > 0.01:
			a.aim_dir = to_p.normalized()
	a._was_inside = a.contains(p.global_position)


## 그 타만의 예고 바닥 (EnemyAttackData.read_floor_by_level): 틀 바닥 lo보다 길면 그것, 적힌 예고 windup보다 길게는 안 한다.
static func own_floor(d: EnemyAttackData, mode: int, lo: float, windup: float) -> float:
	var own := d.read_floor_by_level[mode] if mode >= 0 and mode < d.read_floor_by_level.size() else 0.0
	return maxf(lo, minf(own, windup))


## 공정한 이어치기 타는 보통에서 내닫기를 읽혀도 예고가 그대로 (겨눔은 AttackTrack·EnemyLeap이 따라간다). 어려움부터는 읽는다 —
## 다만 그 난이도에서 '봐도 못 피하는 것'이라 예고를 늘려 둔 타 (AttackLevelData.windup_by_level, 12-25)는 도로 줄이지 않는다.
static func keeps_tell(d: EnemyAttackData, mode: int) -> bool:
	return (d.fair_link and mode == 0) or (d.level_up != null and AttackLevelData.secs(d.level_up.windup_by_level, mode, 0.0) > 0.0)


## 늦은 다시 겨눔 (필살 마지막 칼, BossPilsalDodge.tick): 영웅 지금 자리로 방향·자리를 다시 잡고, 그 전에 빠져나간 회피는 무른다
## (일찍 내닫은 것은 피한 것이 아님 — 다시 겨눈 뒤 내닫아야 피함).
static func reaim(e: Enemy, p: Player) -> void:
	var a := e.attack
	a.target_point = p.global_position
	if a.data.kind != EnemyAttackData.Kind.SHOCKWAVE:
		var to_p := p.global_position - a.aim_origin
		if to_p.length_squared() > 0.01:
			a.aim_dir = to_p.normalized()
	a._evaded = false
	a._was_inside = a.contains(p.global_position)


## 예고 시작 (지옥 늦춤 BossHell.on_windup 뒤): 데이터 늦게 치기. 지옥이면 지옥 늦춤과 큰 쪽.
static func late(e: Enemy) -> void:
	var a := e.attack if BossFrame.of(e) else null
	if a == null or a.data == null or a._chain_hit or a.is_shoot():
		return
	a.late_hold = maxf(a.late_hold if _hell_feint(e) else 0.0, a.data.late_hold)  # 지옥 늦춤 수가 실제로 있을 때만 그 값을 잇는다 (없으면 지난 예고의 늦춤이 남아 번짐 — 검토 12-10)


## 지옥 늦게 치기 수(FEINT_LATE)가 지금 걸려 있나 (BossHell.on_windup이 이번 예고의 late_hold를 썼는지).
static func _hell_feint(e: Enemy) -> bool:
	if e.difficulty_mode < 2 or e.data == null:
		return false
	for t in e.data.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode):
		if t.kind == EnemyTraitData.Kind.FEINT_LATE:
			return true
	return false


## 읽은 이어치기 예고 길이: 남은 무적 + slack, [read_min_windup(또는 lo), 원래 예고] 안 (순수 계산).
static func read_windup(windup: float, invuln: float, f: BossFrameData, lo: float = -1.0) -> float:
	return clampf(invuln + f.read_slack, minf(f.read_min_windup if lo < 0.0 else lo, windup), windup)


## 착지 맞춤 예고 길이: 남은 무적 + read_land_slack, read_min_windup(또는 lo) 이상 (데이터 예고 상한 없음 — 무적 안에 떨어지지 않게, 순수 계산).
static func land_windup(invuln: float, f: BossFrameData, lo: float = -1.0) -> float:
	return maxf(invuln + f.read_land_slack, f.read_min_windup if lo < 0.0 else lo)


## 영웅이 아직 맞지 않는 남은 초 (내닫기 중 + 회피·기술 무적 가운데 긴 쪽, 맞은 뒤 무적은 빼고).
static func invuln_left(p: Player) -> float:
	return maxf(p.skill_invuln_left(), p._dash_time_left if p.is_dashing() else 0.0)


## 내닫기 끝 자리 (내닫기 중이면 남은 시간만큼 앞, 아니면 지금 자리).
static func dash_end(p: Player) -> Vector2:
	return p.global_position + (p.velocity * p._dash_time_left if p.is_dashing() else Vector2.ZERO)
