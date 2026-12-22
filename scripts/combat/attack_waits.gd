class_name AttackWaits
extends RefCounted
## 공격 사이 기다림을 실제로 줄이는 사본 (12-22 사용자 OK, 버그 고침): 공격 간격은 친 뒤 max(회복, 쿨)로 정해지고
## 쿨은 회복 중에도 흐르므로 쿨만 곱하면 회복에 가려 간격에 거의 안 닿았다 (대장 빠르기 아주 빠르게 −9%, 광폭 쿨 ×0.85).
## 그래서 기다림을 정하는 값을 함께 곱한다: 회복·빗나간 회복(rec), 쿨·이어치기 틈(gap). 예고(읽기 시간)·필살은 여기서 안 건드린다.
## 같은 공격은 같은 사본 (done), 이어치기(follow_up)까지.


static func scaled(a: EnemyAttackData, rec: float, gap: float, done: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	scale_into(c, a, rec, gap)
	c.follow_up = scaled(a.follow_up, rec, gap, done)
	return c


## c(사본)의 기다림 = a(원본) × 곱. 이어치기는 부르는 쪽이 잇는다. miss = 빗나간 회복 곱 (음수면 rec).
static func scale_into(c: EnemyAttackData, a: EnemyAttackData, rec: float, gap: float, miss: float = -1.0) -> void:
	c.recovery = a.recovery * rec
	c.miss_recovery = a.miss_recovery * (rec if miss < 0.0 else miss)
	c.cooldown = a.cooldown * gap
	c.follow_gap = a.follow_gap * gap


## 목록 사본.
static func list(src: Array, rec: float, gap: float) -> Array:
	var done := {}
	var out: Array = []
	for p in src:
		out.append(scaled(p, rec, gap, done))
	return out
