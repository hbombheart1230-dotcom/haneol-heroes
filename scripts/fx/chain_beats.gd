class_name ChainBeats
extends RefCounted
## 짜인 연출(FxBeatSeq)을 꺾은 선(별자리·사슬 등) 위에 터뜨린다: 길 = 점들을 잇는 선, 맞은 적 = 선에 닿은 적.
## 적마다 맞는 시각 = 그 적이 닿은 선분의 끝 점이 놓이는 시각 (점 하나에 step초). 기술은 SkillDef.play_beats를 그대로 쓴다.


## 선 위 0~1 자리 (점 사이 고르게).
static func at(pts: PackedVector2Array, p: float) -> Vector2:
	if pts.is_empty():
		return Vector2.ZERO
	if pts.size() == 1:
		return pts[0]
	var f := clampf(p, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - i)


## 선분마다 닿은 적 (처음 닿은 선분만) → [{pos, t, node}]. 선분 i의 시각 = step × (i + 1).
static func hits(ctx: SkillContext, pts: PackedVector2Array, width: float, step: float) -> Array:
	var out := []
	var seen := {}
	for i in range(pts.size() - 1):
		var on := []
		for en in ctx.enemies_near_segment(pts[i], pts[i + 1], width * 0.5):
			if not seen.has(en.get_instance_id()):
				seen[en.get_instance_id()] = true
				on.append(en)
		out.append_array(FxBeatPlay.hits_of(on, step * (i + 1)))
	return out


static func play(def: SkillDef, ctx: SkillContext, pts: PackedVector2Array, width: float, step: float) -> void:
	if def.fx_beats == null or pts.size() < 2:
		return
	var span := pts[pts.size() - 1] - pts[0]
	def.play_beats(pts[0], span, maxf(span.length(), 1.0), func(p: float) -> Vector2: return ChainBeats.at(pts, p), hits(ctx, pts, width, step))
