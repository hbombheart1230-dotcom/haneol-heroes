class_name ClawRake
extends RefCounted
## 묵포공 앞발 할퀴기 (12-23 메인 "벌 빼고 발톱 네 줄만"): 부채 판정 안에 갈라진 붓 획 네 줄이 나란히 비껴 그어졌다가 꼬리부터 마른다.
## 획 = 덮치기와 같은 붓 (ElementStrokeFx, 줄마다 그리기 한 번). 자리는 판정 부채 안에만.


static func play(parent: Node, d: ClawRakeData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	if parent == null or d == null or d.stroke == null:
		return out
	for i in d.radii.size():
		var fx := ElementStrokeFx.new()
		fx.data = d.stroke
		fx.tex = d.stroke.body_tex
		fx.dir = aim.normalized()
		fx.side = side
		fx.half = deg_to_rad(deg) * 0.5 * d.sweep
		fx.radius = radius
		var span := reach(d, i, radius)
		fx.spiral_in = span.x
		fx.spiral_out = span.y
		fx.width = d.width
		fx.delay = d.stagger * i
		fx.z_index = 5
		parent.add_child(fx)
		fx.global_position = origin
		fx._attach()
		out.append(fx)
	return out


## 줄 i의 처음·끝 반지름 (부채 반지름의 몫): 굵기까지 넣어도 부채를 안 넘는다.
static func reach(d: ClawRakeData, i: int, radius: float) -> Vector2:
	var top := 1.0 - d.width * 0.5 / radius
	return Vector2(minf(d.radii[i] * (1.0 - d.slant), top), minf(d.radii[i] * (1.0 + d.slant), top))
