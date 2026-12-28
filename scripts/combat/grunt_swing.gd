class_name GruntSwing
extends RefCounted
## 졸병 예고 몸짓의 칸 나누기 (사용자 12-28 "공격을 하는 예비동작이나 이런게 잘 안보이긴해 특히 잡몹들"): 구운 칸을 예고에 고르게 폈더니
## 치켜든 칸이 맞는 순간에야 나오고 내려친 칸은 0.2초 뒤에 나왔다. 빨리 젖히고 → 가장 크게 젖힌 칸(peak_cell)에서 머물고 →
## 치기 바로 앞에 빠르게 넘어가 → 맞는 순간 strike_cell. 그림 칸만 고른다: 예고 길이·판정·피해는 그대로. 값은 BossMotionData.grunt_*.


## 지금 공격의 [가장 젖힌 칸, 맞는 순간 칸] (없으면 -1). 같은 몸짓을 쓰는 근접 공격으로 바뀌었으면(잔매처럼 여러 적이 함께 쓰는 성질)
## 칸은 시트마다 다르므로 그 적의 원래 공격 값을 쓴다. 쏘기·던지기·돌진은 맞는 때가 따로라 그대로.
static func cells(e: Enemy) -> Vector2i:
	var d := e.attack.data
	if d.strike_cell < 0 and d.peak_cell < 0 and e.data and e.data.attack and d != e.data.attack and d.anim == e.data.attack.anim and d.lob == null \
			and d.kind in [EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.THRUST]:
		d = e.data.attack
	return Vector2i(d.peak_cell, d.strike_cell)


## 지금 예고에 보일 칸.
static func cell(a: EnemyAttack, peak: int, strike: int) -> int:
	return pick(a.windup_ratio(), EnemyAttackPhase.strike_left(a), maxf(a._windup_total, 0.001), mini(peak, strike), strike, BossMotionData.get_default())


## 순수 계산: 진행 0~1, 칠 때까지 남은 초, 예고 길이 → 칸.
static func pick(ratio: float, left: float, total: float, peak: int, strike: int, d: BossMotionData) -> int:
	var between := strike - peak - 1  # 젖힌 칸과 치는 칸 사이의 칸들
	if left <= d.grunt_snap and between > 0:
		return peak + 1 + mini(int((1.0 - left / maxf(d.grunt_snap, 0.001)) * between), between - 1)
	var rise := minf(total * d.grunt_rise, d.grunt_rise_max)
	return mini(int(ratio * total / maxf(rise, 0.001) * peak), peak)
