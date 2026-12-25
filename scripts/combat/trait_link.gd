class_name TraitLink
extends RefCounted
## 중장·정예 성질의 고리 (발 걸기 · 한 발 더, MidBossTraits)는 양념이다 (12-25): 모든 공격 끝에 늘 붙어 어려움부터 중장 셋이 같은 끌기·돌진만
## 되풀이했고 (명량 어려움에서 중장이 연 예고의 48%), 그 고리가 '피한 자리 다시 치기'와 작은 공격(CommanderKit)까지 막았다.
## → 이어 낼지 그때그때 정한다: chance로 뽑고, 같은 적은 잇달아 두 번 안 내고, 함께 있는 적 가운데 한 번에 하나만. 값은 MidBossTraitPool.

## 고리 공격에 붙은 표시 (MidBossTraits._link).
const META := &"mid_trait_follow"
## 큰 공격을 고르는 동안 제 공격이 들고 있는 [고리, 틈] (CommanderKit.untrait → retrait, 끝나면 지운다).
const KEPT := &"mid_trait_kept"
## 이 적이 바로 앞 공격에서 고리를 냈다.
const JUST := &"mid_trait_just"
## 이보다 먼 '끝날 때'는 앞 판의 시계가 남은 것이라 안 본다 (초).
const STALE := 10.0
## 누군가의 고리가 끝날 때까지 (EnemyAttack.now_sec).
static var _busy_until := -INF
## 낸 수·쉰 수 (시험·시뮬).
static var used := 0
static var rested := 0


static func reset() -> void:
	_busy_until = -INF
	used = 0
	rested = 0


static func is_link(d: EnemyAttackData) -> bool:
	return d != null and d.has_meta(META)


## 공격이 끝난 순간 (EnemyAttackPhase.land): 다음이 성질의 고리면 이번엔 쉬는가.
static func rests(a: EnemyAttack) -> bool:
	var next := a.data.follow_up
	if not is_link(next):
		if next == null and not is_link(a.data):
			a.remove_meta(JUST)  # 고리 없이 끝난 제 공격 (사슬 가운데 타는 아직 끝이 아니다)
		return false
	var p := MidBossTraitPool.get_default()
	var now := EnemyAttack.now_sec()
	if is_link(a.data) or a.has_meta(JUST) or (now < _busy_until and _busy_until - now < STALE) or FightRng.f() >= p.link_chance:
		a.remove_meta(JUST)
		rested += 1
		return true
	a.set_meta(JUST, true)
	_busy_until = now + a.data.follow_gap + next.windup + p.link_apart
	used += 1
	return false
