class_name GiantPart
extends RefCounted
## 고정 거대형 부위 파괴 (FixedGiantData.part_*, 명량 구루시마 갈고리 팔 시범): 팔 공격(part_attack)을 겨누거나 거두는 동안
## 맞은 피해가 팔에 쌓이고, part_hp_frac × 최대 체력을 넘으면 팔이 부서진다 — 휘청 + 글자, 그 공격이 공격 목록에서 영영 빠지고
## 쇠갈고리 그림도 사라진다 (GiantDeck). 단계 넘김·광폭이 목록을 갈아 끼워도 다시 뺀다 (tick).

## 부서진 팔 수 (시험·시뮬 기록).
const BROKEN := &"giant_parts_broken"


## 팔이 나와 있나 (팔 공격을 겨누거나 거두는 중).
static func exposed(g: FixedGiant) -> bool:
	var a := g.boss.attack if g and is_instance_valid(g.boss) else null
	return a != null and a.data != null and a.state != EnemyAttack.State.READY and String(a.data.resource_name) == g.data.part_attack


## 우두머리가 맞았다 (EnemyDamage).
static func on_damage(e: Enemy, applied: int) -> void:
	var g := FixedGiant.of(e)
	if g == null or g.data.part_attack == "" or g.part_broken or applied <= 0 or not exposed(g):
		return
	g.part_dmg += applied
	if g.part_dmg >= g.data.part_hp_frac * e.health.max:
		_break(g)


static func _break(g: FixedGiant) -> void:
	g.part_broken = true
	var e := g.boss
	e.set_meta(BROKEN, int(e.get_meta(BROKEN, 0)) + 1)
	BossReel.reel(e, g.data.part_reel)
	strip(g)
	var fb := Feedback.instance
	if fb and fb.fx and g.data.part_label != "":
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * e.size_mult * 2.4), g.data.part_label, Color(1.0, 0.82, 0.3))
	Feedback.poise_broken(e.global_position, true)


## 부서진 팔 공격을 공격 목록에서 뺀다 (쉬는 틈에만 — 예고·이어치기 중이면 다음 틱).
static func strip(g: FixedGiant) -> void:
	var a := g.boss.attack
	if a == null or a.state != EnemyAttack.State.READY or a.is_chaining() or a.has_meta(BossBigBeat.LOCK):
		return
	var keep := a.patterns.filter(func(p: EnemyAttackData) -> bool: return String(p.resource_name) != g.data.part_attack)
	if keep.size() == a.patterns.size() or keep.is_empty():
		return
	var cur := a.data
	a.set_patterns(keep)
	if cur and String(cur.resource_name) != g.data.part_attack and keep.has(cur):
		AttackSwap.restore(a, cur)  # 고르던 공격은 그대로


## 매 틱 (FixedGiant.tick): 부서진 뒤 단계 넘김이 팔 공격을 다시 넣었으면 뺀다.
static func tick(g: FixedGiant) -> void:
	if g.part_broken:
		strip(g)
