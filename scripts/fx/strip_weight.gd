class_name StripWeight
extends RefCounted
## 띠 그림 한 장뿐인 기술(당기기·붙잡기)의 등급 (37): 띠는 이미 예고보다 넓어 굵게 할 수 없다 — 보통보다 높은 등급이면
## 가는 가닥 하나가 흔들림을 거꾸로 하여 본 띠와 엇갈리며 감기고 (꼬인 밧줄, 옆에 놓인 복사가 아니게) 둘 다 finish_hold초 더 머문다.
## 더 긋는 가닥은 판정 폭 × over_max 안에만. 그림만.

const AGAIN := "again"  ## 계획(EnemyAttackFx.plan)에 넣는 값: 한 줄 더 그을 판정 폭 px
const THIN := 0.7  ## 더 긋는 가닥의 굵기 ÷ 본 띠
const SPAN := Vector2(0.07, 0.9)  ## 더 긋는 가닥이 감기는 구간 (본 띠 길이의 몫): 시작과 끝이 다르고 결이 어긋난다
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
		var from: Vector2 = p["a"]
		var way: Vector2 = (p["b"] as Vector2) - from
		var n := dec.strip_count()
		_one(dec, v, from + way * SPAN.x, from + way * SPAN.y, again_w(w, judged), true)
		if dec.strip_count() > n:
			dec._strips[-1]["flip"] = -1.0


## 더 긋는 가닥의 폭 (순수, 시험용): 칠해진 끝이 판정 폭 × over_max를 넘지 않게.
static func again_w(w: float, judged: float) -> float:
	var data := FxWeightData.data()
	return minf(w * THIN, judged * data.over_max * 0.5 / PAINTED)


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
