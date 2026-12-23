class_name AnswerSplit
extends RefCounted
## 한 번의 넓은 베기가 답 물건(와키 군기 · 모용희 도장 · 시마즈 북수 …)을 여럿 함께 쓸지 못하게 (12-23 메인).
## 베기 한 번(겹물결·거듭 베기의 덧타도 각각 한 번)에서: 맞은 답 물건이 둘 이상이면 겨눈 쪽(부채 가운데에 가장 가까운 각도) 하나만 온 피해,
## 나머지는 AnswerSplitData.share. 답 물건이 아닌 적(졸병·대장 몸)은 그대로. 영웅마다 넓은 기술이 같은 규칙을 쓰려면 shares → dmg만 부르면 된다.

## 답 물건이라는 표 (BossFrame.note_plant·PilsalAnswerStart.dress가 붙임).
const META := &"answer_thing"


static func tag(w: Node) -> void:
	if w:
		w.set_meta(META, true)


static func is_thing(en: Node) -> bool:
	return en != null and en.has_meta(META)


## 맞은 목록 targets에서 겨눈 답 물건(aim 쪽 각도가 가장 작은 것, 같으면 가까운 것)만 빼고 나머지 답 물건의 id → 몫.
## 답 물건이 둘 미만이면 빈 사전 (나눌 것 없음).
static func shares(targets: Array, center: Vector2, aim: Vector2, share: float = -1.0) -> Dictionary:
	var things: Array = targets.filter(func(en: Variant) -> bool: return is_instance_valid(en) and is_thing(en))
	var out := {}
	if things.size() < 2:
		return out
	var k := share if share >= 0.0 else AnswerSplitData.get_default().share
	var aimed: Node2D = things[0]
	var best := INF
	for en: Node2D in things:
		var off := en.global_position - center
		var score := absf(aim.angle_to(off)) * 10000.0 + off.length()  # 각도 먼저, 같으면 가까운 것
		if score < best:
			best = score
			aimed = en
	for en: Node2D in things:
		if en != aimed:
			out[en.get_instance_id()] = k
	return out


## 맞는 적 en의 이번 베기 피해 (shares에 있으면 몫만큼, 최소 1).
static func dmg(shared: Dictionary, en: Node, d: int) -> int:
	if shared.is_empty() or en == null or not shared.has(en.get_instance_id()):
		return d
	return maxi(roundi(d * float(shared[en.get_instance_id()])), 1)
