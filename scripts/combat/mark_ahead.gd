class_name MarkAhead
extends RefCounted
## 두 발 표시 (BossMarkData.Place.AHEAD, 38 구루시마 화포): 한 발은 영웅이 선 자리(예고 자리), 한 발은 영웅이 가던 쪽 앞 spread px.
## 둘 다 예고 처음부터 보이고 같은 때 터진다. 서 있었으면 한 발. 두 원 사이는 늘 GAP px 넘게 비고,
## 앞자리가 전장 밖이거나 내닫기 한 번으로 빠질 곳이 하나도 없으면 앞 발을 깔지 않는다 (벽 쪽으로 가두지 않게).

## 두 원 사이에 남는 길 (px, 자료가 좁아도 이만큼은 벌린다).
const GAP := 100.0
## 이 걸음(px/초)보다 느리면 서 있는 것.
const WALK := 60.0


## 표시 자리들. 첫 자리 = 예고 자리, 둘째 = 앞자리 (있으면).
static func spots(a: EnemyAttack, d: BossMarkData, p: Player, sp: EnemySpawner) -> Array[Vector2]:
	var out: Array[Vector2] = [a.target_point]
	if p == null or not is_instance_valid(p):
		return out
	var go := p.velocity if p.is_dashing() else p.walk_velocity()  # 제 걸음만 (velocity에는 구루시마 조류·끌림이 섞여, 서 있어도 가는 것으로 보인다)
	if go.length() < WALK or not (d.ahead_share >= 1.0 or FightRng.f() < d.ahead_share):
		return out
	var far := maxf(d.spread, a.data.radius + d.radius + GAP)
	var at := a.target_point + go.normalized() * far
	if sp == null or sp.bounded(at).distance_to(at) <= 2.0:
		out.append(at)
	return out


## 깐 뒤: 빠질 길이 없으면 앞 발을 거둔다.
static func settle(a: EnemyAttack, marks: Array[BossMark], p: Player, sp: EnemySpawner) -> void:
	if marks.size() < 2 or BossMark.leaves_way(a, marks, p, sp):
		return
	var m: BossMark = marks.pop_back()
	m.struck = true
	m.queue_free()
