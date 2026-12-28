class_name StripWeight
extends RefCounted
## 띠 그림 한 장뿐인 기술(당기기·붙잡기)의 등급 (37): 띠는 이미 예고보다 넓어 굵게 할 수 없다 — 보통보다 높은 등급이면
## 같은 띠를 가늘게 한 줄 더 긋고 둘 다 finish_hold초 더 머문다. 더 긋는 줄은 판정 폭 × over_max 안에만. 그림만.

const AGAIN := "again"  ## 계획(EnemyAttackFx.plan)에 넣는 값: 한 줄 더 그을 판정 폭 px
const SIDE := 0.2  ## 가운데에서 비켜난 몫 (판정 폭). 띠 가운데보다 곁이라 두 줄로 읽힌다
const PAINTED := 0.46  ## 띠 그림에서 칠해진 반폭의 몫 (북방·왜군 0.45, 죽림공 0.49의 끝 가시 빼고 0.46)


## 이 기술의 그림이 띠 하나뿐이고 등급이 보통보다 높으면 계획에 적는다. 맞닿음 그림이나 원소 획이 이미 크는 기술은 그대로.
static func mark(p: Dictionary, d: EnemyAttackData, impact: SkillVfxData, fx: EnemyFxSet, tier: int, normal: int) -> void:
	if tier <= normal or impact != null or not bool(p.get("strip", false)) or d.swept() or d.width <= 0.0:
		return
	var el := fx.element_set() if fx else null
	if el == null or el.strike_for(int(d.kind)) == null:
		p[AGAIN] = d.width


## 띠를 긋는다 (EnemyAttackFx.play). w = 띠 폭.
static func draw(dec: VfxDecals, v: SkillVfxData, p: Dictionary, w: float) -> void:
	var judged := float(p.get(AGAIN, 0.0))
	_one(dec, v, p["a"], p["b"], w, judged > 0.0)
	if judged > 0.0:
		var side := ((p["b"] as Vector2) - (p["a"] as Vector2)).normalized().orthogonal() * judged * SIDE
		_one(dec, v, p["a"] + side, p["b"] + side, again_w(w, judged), true)


## 한 줄 더의 폭 (순수, 시험용): 칠해진 끝이 판정 폭 × over_max를 넘지 않게.
static func again_w(w: float, judged: float) -> float:
	var data := FxWeightData.data()
	return minf(w * data.THICK_AGAIN, judged * (data.over_max * 0.5 - SIDE) / PAINTED)


static func _one(dec: VfxDecals, v: SkillVfxData, a: Vector2, b: Vector2, w: float, longer: bool) -> void:
	var n := dec.strip_count()
	if not BossBrush.swing(dec, v, a, b, w):  # 대장 원소 붓: 사임당 칼질 띠
		dec.strip_for(v, a, b, 0, w)
	if not longer or dec.strip_count() <= n:
		return
	var it: Dictionary = dec._strips[-1]
	if it.has("swing"):
		it["swing"] = held(it["swing"])
	it["life"] = float(it["life"]) + FxWeightData.data().finish_hold


static var _held := {}


## 다 그은 뒤 finish_hold초 더 머무는 칼질 띠 자료 (한 번 만들어 둠).
static func held(sw: SwingStripData) -> SwingStripData:
	if not _held.has(sw):
		var out := sw.duplicate() as SwingStripData
		out.hold += FxWeightData.data().finish_hold
		_held[sw] = out
	return _held[sw]
