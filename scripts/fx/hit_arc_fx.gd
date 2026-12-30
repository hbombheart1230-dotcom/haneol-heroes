class_name HitArcFx
extends RefCounted
## 정예·중장이 친 순간의 붓 호를 전장의 제 획으로 (39 한산 은빛, BossElementSet.hit_stroke): 공용 초승달 한 장(TroopHitData.arc_art) 대신
## 원소의 휜 획 하나를 같은 초승달 길에 긋는다. 크기·자라는 몫·다가오는 길(TroopHitFx.arc_way)·때는 공용 호와 같고, 몸 아래에 깔려 때린 놈의 다리를 안 가린다.

const FLAT := 0.53  ## 공용 호의 높이 ÷ 너비
const THICK := 0.135  ## 획 폭 ÷ 너비 (앞 배는 앞뒤로 늘어나 더 굵다. 그림이 폭을 다 채우지 않아 공용 호의 배와 비슷해지는 값)


## 앞뒤로 늘이는 몫 (순수): 반원을 공용 호의 너비만큼 겨눈 쪽으로 편다.
static func stretch() -> float:
	return 2.0 / FLAT


## 나이 몫 k(0~1)의 크기 배율 (순수): 공용 호(PaintFlashLayer)와 같은 곡선.
static func grown(k: float) -> float:
	return 1.0 + TroopHitFx.ARC_GROW * (1.0 - (1.0 - k) * (1.0 - k))


## at = 맞닿는 자리(몸 높이), wide = 공용 호의 너비 px, way = TroopHitFx.arc_way.
static func play(parent: Node, s: ElementStrokeData, at: Vector2, aim: Vector2, wide: float, way: Vector2) -> ElementStrokeFx:
	if parent == null or not parent.is_inside_tree() or s == null or s.body_tex == null:
		return null
	var fx := ElementStrokeFx.new()
	fx.data = s
	fx.tex = s.body_tex
	fx.width = wide * THICK
	fx.radius = wide * FLAT * 0.5 - fx.width * 0.5
	fx.half = PI * 0.5
	fx.spiral_in = 1.0
	fx.spiral_out = 1.0
	fx.rotation = aim.angle()
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	fx._t = s.start_age()
	parent.add_child(fx)
	fx._attach()
	var life := TroopHitData.get_default().arc_time
	var me: WeakRef = weakref(fx)
	var pose := func(k: float) -> void:
		var f := me.get_ref() as ElementStrokeFx
		if f:
			f.scale = Vector2(stretch(), 1.0) * grown(k)
			f.global_position = at + aim * (way.x + way.y * k * life - wide * 0.5 * grown(k))
	pose.call(0.0)
	fx.create_tween().tween_method(pose, 0.0, 1.0, life)
	return fx
