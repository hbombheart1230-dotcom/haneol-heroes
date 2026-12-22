class_name BandMarkFx
extends RefCounted
## 띠 표시(BossMark BAND)가 터질 때 그 적의 띠 그림을 띠를 따라 한 번 긋는다 (12-22 메인): 예전엔 가운데에 그림 한 장뿐이거나 아무것도
## 없어서, 돌진·찌르기 양옆 띠(lane_flanks)에 맞아도 까닭이 안 보였다. 겉모습만 — 판정·예고 그대로.
## 넓은 띠는 줄 몇 개로 나눠 폭을 채운다 (줄 폭의 합 = 띠 폭이라 밖으로 안 넘침). 몸 아래 바닥 층, 짧게.

## 줄 하나의 바라는 폭(px)과 최대 줄 수 (CombatFeelData.max_strips 12: 양옆 띠 둘 × 3 = 6).
const LANE_W := 110.0
const LANES_MAX := 3
const TIME := 0.32
const REVEAL := 0.08

static var _made := {}


## 그을 띠 그림: 벌의 band_vfx → 영웅급 돌진·찌르기 → 벌 돌진·찌르기·끌기 (원소·새 그림으로 갈아 끼운 것). 없으면 null.
static func pick(fx: EnemyFxSet) -> SkillVfxData:
	if fx == null:
		return null
	if fx.band_vfx:
		return fx.band_vfx
	var k := EnemyAttackData.Kind
	var found: Array[SkillVfxData] = [fx.hero_slot(EnemyFxSet.Slot.STRIKE, k.CHARGE), fx.hero_slot(EnemyFxSet.Slot.STRIKE, k.THRUST)]
	for kind in [k.CHARGE, k.THRUST, k.PULL]:
		found.append(fx.get_slot(EnemyFxSet.Slot.STRIKE, kind))
	for v in found:
		if v and (v.strip or v.strip_sheet):
			return BossElementFx.swap_any(fx, fx.swapped(v))
	return null


## 짧고 가벼운 사본: 띠 한 장만 (밑 그림자·빛 번짐은 줄마다 그리기가 늘어 뺌).
static func light(v: SkillVfxData) -> SkillVfxData:
	if v == null:
		return null
	var out: SkillVfxData = _made.get(v)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.strip_time = TIME
		out.strip_reveal = REVEAL
		out.strip_light = null
		out.ink_shadow = Color(0, 0, 0, 0)
		out.glow = 0.0
		_made[v] = out
	return out


## 줄 자리 (순수, 시험용): [{a, b, w}] — 띠 가운데 pos, 긴 쪽 dir, 길이 length, 폭 width.
static func lanes(pos: Vector2, dir: Vector2, length: float, width: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if length <= 1.0 or width <= 1.0:
		return out
	var n := clampi(roundi(width / LANE_W), 1, LANES_MAX)
	var w := width / n
	var d := dir.normalized()
	for i in n:
		var c := pos + d.orthogonal() * (-width * 0.5 + w * (i + 0.5))
		out.append({"a": c - d * length * 0.5, "b": c + d * length * 0.5, "w": w})
	return out


static func play(m: BossMarkData, fx: EnemyFxSet, pos: Vector2, dir: Vector2, length: float) -> void:
	var dec := EnemyAttackFx.floor_layer()
	var v := light(EnemyAttackFx.framed(pick(fx), fx))
	if dec == null or v == null:
		return
	for l in lanes(pos, dir, length, m.band_width):
		dec.strip(v.strip_at(0.0), l["a"], l["b"], l["w"], v.strip_time, v.strip_reveal, 1.0, v.bright_for(0), v)
