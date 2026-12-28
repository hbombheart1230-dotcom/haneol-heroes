class_name FlankWait
extends RefCounted
## 줄 공격 양옆 띠가 줄보다 늦게 터지는 초를 난이도별로 (BossFeelData.flank_wait_by_level, 12-28 오시와케 어려움 0.6초):
## 줄을 내닫아 피하고 띠에 내려앉아도 한 번 더 내닫거나 걸어서 나갈 틈. 늦춘 띠는 터지는 때에 맞춰 차오르고 마지막에만 번쩍인다.

## 그 공격에 깐 띠가 줄 뒤 몇 초에 터지나 (EnemyAttack meta, 호위가 그때까지 끼어들지 않게 — BossEscort.resting).
const WAIT := &"flank_wait"


## 늦춘 초 (0 = 늦추지 않음, 표시 자료의 strike_delay 그대로).
static func of(e: Enemy, d: BossMarkData) -> float:
	var feel := e.data.boss_feel if e and e.data else null
	if feel == null or d == null or d.place != BossMarkData.Place.FLANKS:
		return 0.0
	var by := feel.flank_wait_by_level
	return by[e.difficulty_mode] if e.difficulty_mode >= 0 and e.difficulty_mode < by.size() else 0.0


## 표시를 깔 때: 늦추면 그 표시와 공격에 적는다.
static func lay(m: BossMark, e: Enemy) -> void:
	m.wait = of(e, m.data)
	m.lead = e.attack._windup_total
	e.attack.set_meta(WAIT, m.wait)


## 늦춘 띠가 찬 정도 (예고 시작 0 → 터질 때 1). 줄이 칠 때도 끊기지 않고 이어진다.
static func filled(m: BossMark) -> float:
	var all := maxf(m.lead + m.wait, 0.01)
	if m._fire_left >= 0.0:
		return clampf(1.0 - m._fire_left / all, 0.0, 1.0)
	return m.source.attack.windup_ratio() * m.lead / all


## 호위가 기다릴 초: 양옆 띠가 있는 공격이고 늦췄으면 그만큼 (아니면 base).
static func after(a: EnemyAttack, base: float) -> float:
	return base if BossEscort.plain(a.data) else maxf(base, float(a.get_meta(WAIT, 0.0)))


## 늦춘 띠가 남은 동안 대장은 회복에 머문다: 다음 줄·다음 띠·호위의 예고가 이 띠와 겹치지 않게 (광폭 뒤엔 회복이 0.3초도 안 된다).
static func hold(m: BossMark) -> void:
	var a := m.source.attack if m.wait > 0.0 and is_instance_valid(m.source) else null
	if a and a.state == EnemyAttack.State.RECOVER and a._timer < m._fire_left:
		a._timer = m._fire_left
		a._recover_total = maxf(a._recover_total, a._timer)


## 늦춘 띠를 거둘 때: 대장이 쓰러졌거나 무력화됐다.
static func gone(m: BossMark) -> bool:
	return m.wait > 0.0 and (not is_instance_valid(m.source) or m.source.health == null or m.source.health.is_dead() or BossBreak.broken(m.source))


## 늦춘 띠에서 내닫아 나왔다가 도로 들어와 서 있나: 앞서 피한 것으로 치지 않는다 (0.15초일 때는 돌아올 틈이 없었다).
static func back(m: BossMark) -> bool:
	return m.wait > 0.0 and m.contains(m.player.global_position) and not m.player.is_dashing()
