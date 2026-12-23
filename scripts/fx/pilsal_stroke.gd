class_name PilsalStroke
extends ElementStrokeFx
## 필살 마지막 타의 큰 획 하나 (12-23 사용자 "추가 효과 그림들 너무 다 덩어리들이잖아"): 정한 길을 붓이 지나가며 긋고 → 머물고 → 꼬리부터 마른다.
## 같은 조각을 여러 번 찍거나 그림을 띄워 옮기지 않는다 — 움직임은 붓끝이 길을 가는 것뿐이다. 길은 굽어도 된다 (물살이 휘감아 쓸기).

var pts := PackedVector2Array()  # 고르게 나눈 길
var even := false  # 고른 빠르기로 (느리게 밀려오는 눈사태). 끄면 빨리 나가 끝에서 느려진다


## 길(이은 점들)을 부드럽게 휘어 획 하나로. ink = 판정에 맞춘 먹 폭, mid = 획 그림에서 먹의 가운데 (그림 높이 몫).
static func along_path(parent: Node, d: ElementStrokeData, path: PackedVector2Array, ink: float, ink_k: float, mid: float) -> PilsalStroke:
	if parent == null or d == null or d.body_tex == null or path.size() < 2:
		return null
	var fx := PilsalStroke.new()
	fx.data = d
	fx.tex = d.body_tex
	fx.width = ink / ink_k / maxf(d.grow, 1.0)
	fx.pts = smooth(path)
	fx.pts = shifted(fx.pts, ink / ink_k * (0.5 - mid))  # 먹이 그림 한가운데가 아니어도 길의 가운데에 오게
	fx.line_len = maxf(length_of(fx.pts), 0.001)  # 0이면 부모가 보통 호로 그린다 (point()를 안 봄)
	fx._t = d.start_age()
	fx.z_index = 5
	if d.under_bodies:
		fx.z_as_relative = false
		fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx._attach()
	return fx


func point(p: float) -> Vector2:
	var x := clampf(p, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)


func tip() -> float:
	return clampf(age() / maxf(data.draw_on, 0.001), 0.0, 1.0) if even else super()


## 순수: 이은 점들을 지나는 부드러운 길을 고르게 n마디로.
static func smooth(path: PackedVector2Array, n: int = 96) -> PackedVector2Array:
	var c := Curve2D.new()
	c.bake_interval = 8.0
	for i in path.size():
		var t := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) / 6.0
		c.add_point(path[i], -t, t)
	var out := PackedVector2Array()
	var full := c.get_baked_length()
	for i in n + 1:
		out.append(c.sample_baked(full * i / n))
	return out


## 순수: 길을 옆으로 (획 그림의 v가 커지는 쪽) px만큼.
static func shifted(path: PackedVector2Array, px: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in path.size():
		var t := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		out.append(path[i] + Vector2(-t.y, t.x) * px)
	return out


static func length_of(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, path.size()):
		n += path[i].distance_to(path[i - 1])
	return n
