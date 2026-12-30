class_name FollowShare
extends RefCounted
## 섞어서 잇는 '피한 자리 이어 치기' (AttackLevelData.follow_share_by_level, 38 순한 대장): 첫 타를 피했을 때 난이도별 몫만큼만 둘째 타를 잇는다.
## 늘 잇지 않아서 외워 두고 피하지 못한다. 안 이으면 첫 타의 때릴 틈이 그대로다. 둘째 타의 예고·바닥 그림은 여느 이어치기와 같다.
## 둘째 타 뒤에는 광폭이어도 follow_rest초는 쉰다. 대장이 화면 밖이면 잇지 않고, 이은 뒤 못 치고 묵으면 버린다.
## 몫을 적지 않은 공격은 난수도 뽑지 않는다 (예전 그대로).

const SHARE := &"follow_share"


## 이 난이도에 붙일 것인가 (몫이 비면 늘).
static func wanted(u: AttackLevelData, level: int) -> bool:
	return u.follow_share_by_level.is_empty() or share(u, level) > 0.0


static func share(u: AttackLevelData, level: int) -> float:
	return u.follow_share_by_level[clampi(level, 0, u.follow_share_by_level.size() - 1)]


## BossLevels가 둘째 타를 붙인 사본에 이 난이도의 몫을 적는다 (뒤의 사본들도 이어받는다).
static func mark(c: EnemyAttackData, u: AttackLevelData, level: int) -> void:
	if not u.follow_share_by_level.is_empty():
		c.set_meta(SHARE, share(u, level))


## 한 타가 끝난 순간 (EnemyAttackPhase.land). 첫 타: 이번에 이을지 정한다 — 맞은 타도 뽑아 둔다 (늦은 회피로 봐준 뒤에도 몫대로).
## 둘째 타: 때릴 틈을 지킨다.
static func settle(a: EnemyAttack, r: EnemyAttack.Result, player: Player) -> void:
	if linked(a):
		_rest(a, maxf(a._timer, a.last_struck.level_up.follow_rest))
	if a._skip_follow or a.data.follow_up == null or not a.data.has_meta(SHARE):
		return
	var u := a.data.level_up
	var near := player != null and u.follow_min_dist > 0.0 and a.aim_origin.distance_to(player.global_position) < u.follow_min_dist
	if near or _off_screen(a) or FightRng.f() >= float(a.data.get_meta(SHARE)):
		a._skip_follow = true
	elif r != EnemyAttack.Result.HIT and u.follow_recovery > 0.0:
		_rest(a, u.follow_recovery)


## 늦은 회피로 봐준 첫 타 (EnemyAttackPhase.forgive): 제때 피한 것과 같은 박자로 잇는다.
static func forgiven(a: EnemyAttack) -> void:
	if a._skip_follow or not a.data.has_meta(SHARE) or a.data.level_up.follow_recovery <= 0.0:
		return
	a._recover_total = a.data.level_up.follow_recovery
	a._timer = maxf(a._recover_total - a._since_strike, 0.02)


## 지금 수(또는 기다리는 다음 수)가 섞어서 이은 둘째 타인가.
static func linked(a: EnemyAttack) -> bool:
	return (a._chain_hit or a._chained) and a.last_struck != null and a.last_struck.has_meta(SHARE) and a.last_struck.follow_up == a.data


static func _rest(a: EnemyAttack, secs: float) -> void:
	a._timer = secs
	a._recover_total = secs


static func _off_screen(a: EnemyAttack) -> bool:
	return a.start_check.is_valid() and not bool(a.start_check.call(a.aim_origin))
