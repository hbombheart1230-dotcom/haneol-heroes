class_name YiBowStroke
extends Node2D
## 휜 칼 획 (울돌목 넓게, 32): 벌어진 부채를 따라 앞으로 휜 붓 획 하나. 굵기·그어짐·마름은 순신 칼 띠 값(SwingStripData) 그대로이고
## 길만 휜다. 곧은 띠(VfxDecals.swing)는 부채가 반 바퀴에 가까우면 몸을 가로지른다. 그물 하나 = 그리기 한 번. 그림만, 판정 없음.
## bow 0이면 곧은 줄과 같은 길, 1이면 양 끝이 몸 옆까지 내려온 초승달 (등 뒤로는 안 간다).

const SEGS := 48  ## 마디가 많을수록 가장자리가 매끈 (28 → 48: 마른 자리가 계단으로 보이던 톱니)
const SMOOTH := 2  ## 폭을 정할 때 이웃 마디 몫을 이만큼 양옆으로 평균 (붓결 틈은 색 알파에만 남는다)
const ACROSS := [0.0, 0.28, 0.6, 1.0]  ## 앞날(바깥)에서 안쪽으로: 앞 둘은 흰 물빛, 뒤 둘은 남색
const THIN := [1.0, 1.0, 0.62, 0.34]  ## 줄마다 먹의 양: 안쪽일수록 붓결 틈으로 바닥이 비친다 (통짜 푸른 칼날로 안 읽히게)
const FOAM := Color(0.93, 0.98, 1.0)

static var _tinted: ShaderMaterial  ## 곧은 띠의 붓 재질에 "정점 색 그대로"만 켠 것 (획마다 새로 안 만든다)
static var _tinted_of: Material

var tex: Texture2D
var sw: SwingStripData
var width := 60.0
var dir := Vector2.RIGHT
var side := 1.0  ## 긋는 쪽 (번갈아 왼쪽부터 · 오른쪽부터)
var reach := 260.0
var bow := 0.0
var tilt := 0.0
var fit := 1.0  ## 바깥 가장자리를 맞는 크기 안에 두는 길 배율 (fit_to)
var ink := Color.WHITE  ## 획 안쪽 물빛 (흰색 = 예전 회색 붓)
var _t := 0.0
var _seed := 0
## 33 칼바람 초승달: arc_half > 0이면 영웅 둘레 반지름 arc_r 원호 (양 끝이 부채 끝, 불룩한 쪽이 앞). fly_t > 0이면 fly_t0초부터 fly_t초 동안
## 반지름이 fly_r0 → arc_r로 앞으로 날아간다 (막타). 부채 폭에 맞춰 호가 같이 넓어진다.
var arc_half := 0.0
var arc_r := 0.0
var fly_r0 := 0.0
var fly_t0 := 0.0
var fly_t := 0.0
## 33 막타 초승달 (cres_th > 0): 앞날(바깥 가장자리)을 반지름 cres_rc 원호에 고정하고 안쪽으로만 th × sin(πp)^exp 두껍다.
## 그림은 가운데 부분(cres_x0~x1)을 접지 않고 왼→오 한 번, 세로는 열마다 칠해진 위끝~아래끝(cres_tab)으로 편다.
var cres_th := 0.0
var cres_exp := 0.75
var cres_out := 0.0  ## 앞날에서 바깥으로 나가는 px (은백 물결)
var cres_x0 := 0.14
var cres_x1 := 0.72
var cres_tab := PackedFloat32Array()  ## 열 24개: 위끝 24개 뒤에 아래끝 24개
var cres_thin := [1.0, 0.95, 0.9, 0.85]
var cres_chord := 550.0
var cres_chord0_k := 0.7  ## 날아가기 시작할 때 현 길이 몫
var fly_half0 := 0.0  ## 날아가기 시작할 때의 반각 (좁은 반지름에서도 폭이 처음부터 넓게)


## 이 부채 각이면 얼마나 휘나 (0 = 0장의 곧은 줄, 1 = 180도).
static func bow_of(cone_deg: float, straight_deg: float) -> float:
	return clampf((cone_deg - straight_deg) / maxf(180.0 - straight_deg, 1.0), 0.0, 1.0)


static func spawn(ctx: SkillContext, p_tex: Texture2D, p_sw: SwingStripData, center: Vector2, p_dir: Vector2, p_side: float,
		p_reach: float, p_bow: float, w: float, p_tilt: float = 0.0, p_ink: Color = Color.WHITE, edge: float = 0.0) -> YiBowStroke:
	if p_tex == null or p_sw == null or ctx == null or ctx.world == null or not ctx.world.is_inside_tree():
		return null
	var decals := Feedback.instance.decals if Feedback.instance else null
	if decals == null or not is_instance_valid(decals) or not decals.is_inside_tree():  # 붓 재질이 없으면 안 그린다 (곧은 띠와 같게)
		return null
	var n := YiBowStroke.new()
	n.tex = p_tex
	n.sw = p_sw
	n.dir = p_dir.normalized()
	n.side = signf(p_side) if p_side != 0.0 else 1.0
	n.reach = p_reach
	n.bow = p_bow
	n.width = w
	n.tilt = p_tilt
	if edge > 0.0:
		n.fit_to(edge)
	n.ink = Color.WHITE.lerp(p_ink, lerpf(0.4, 1.0, p_bow))  # 장마다 짙어진다
	n._seed = int(absf(center.x) * 7.0 + absf(center.y) * 13.0) + int(n.side) * 5 + roundi(rad_to_deg(p_tilt)) * 3  # 벰마다 다르게 마른다
	n.material = _tint_of(decals.material)  # 곧은 칼 띠와 같은 층·같은 붓 재질
	n.z_as_relative = decals.z_as_relative
	n.z_index = decals.z_index
	decals.get_parent().add_child(n)
	decals.get_parent().move_child(n, decals.get_index() + 1)
	n.global_position = center
	return n


## 획의 바깥 가장자리(가장 굵을 때)가 몸에서 edge px를 안 넘게 길을 줄인다 (그림 = 맞는 크기). 굵기는 그대로.
func fit_to(edge: float) -> void:
	fit = 1.0
	var k := 1.0
	for i in SEGS + 1:
		var p := float(i) / SEGS
		k = minf(k, (edge - _half(p)) / maxf(point(p).length(), 1.0))
	fit = maxf(k, 0.1)


func _half(p: float) -> float:
	return width * (sw.width_k * sw.profile(p) if sw else 1.0) * 0.5


static func _tint_of(m: Material) -> Material:
	if not m is ShaderMaterial:
		return m
	if _tinted == null or _tinted_of != m:
		_tinted_of = m
		_tinted = m.duplicate() as ShaderMaterial
		_tinted.set_shader_parameter(&"tinted", true)
	return _tinted


## 길 위 p(0 = 긋기 시작 → 1 = 끝)의 자리 (몸 기준). 양 끝은 부채 끝, 가운데가 앞으로 나간다. 긋는 쪽은 곧은 칼자국·날림(blow_side)과 같다.
## 기운 획(한 번 더)은 뒤로 처지는 끝만큼 통째로 앞으로 민다 (등 뒤로 안 감).
func point(p: float) -> Vector2:
	if arc_half > 0.0:
		return (dir * _arc_now()).rotated((p * 2.0 - 1.0) * side * _half_now() + tilt)
	var u := (p * 2.0 - 1.0) * side
	var ends := reach * cos(deg_to_rad(70.0 + 20.0 * bow))  # 곧은 줄이 지나던 앞 거리 → 몸 옆
	var mid := lerpf(ends, reach * 0.78, minf(bow * 1.6, 1.0))
	var half := reach * lerpf(1.27, 1.0, bow)
	var across := half * sin(u * PI * 0.5 * maxf(bow, 0.01)) / sin(PI * 0.5 * maxf(bow, 0.01))
	var back := maxf(half * sin(absf(tilt)) - ends * cos(tilt), 0.0)
	return (dir * lerpf(mid, ends, u * u) - dir.orthogonal() * across).rotated(tilt) * fit + dir * back * fit


func _half_now() -> float:
	if fly_t <= 0.0 or fly_half0 <= 0.0:
		return arc_half
	var k := clampf((_t - fly_t0) / fly_t, 0.0, 1.0)
	return lerpf(fly_half0, arc_half, 1.0 - (1.0 - k) * (1.0 - k))


func _arc_now() -> float:
	if fly_t <= 0.0:
		return arc_r
	var k := clampf((_t - fly_t0) / fly_t, 0.0, 1.0)
	return lerpf(fly_r0, arc_r, 1.0 - (1.0 - k) * (1.0 - k))  # 처음 빠르게 나가 길이 끝에서 닿는다


func _process(delta: float) -> void:
	_t += delta
	if _t >= sw.life():
		queue_free()
		return
	queue_redraw()


## 이웃 마디까지 평균낸 알파 (가장자리 폭용): 마디마다 폭이 톱니처럼 뛰지 않게.
static func _soft(a: PackedFloat32Array, i: int) -> float:
	var sum := 0.0
	var n := 0
	for j in range(maxi(i - SMOOTH, 0), mini(i + SMOOTH, a.size() - 1) + 1):
		sum += a[j]
		n += 1
	return sum / float(n)


func _draw() -> void:
	var k := sw.shown(_t)
	if k <= 0.001 or tex == null:
		return
	if cres_th > 0.0:
		_draw_crescent(k)
		return
	var w := width * sw.volume(_t) * sw.width_k
	var br := sw.ink(_t) * sw.bright_k
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var row := ACROSS.size()
	var front := 1.0 if (point(0.51) - point(0.49)).orthogonal().dot(dir) > 0.0 else -1.0  # 앞날 쪽
	var alphas := PackedFloat32Array()
	for i in SEGS + 1:
		alphas.append(sw.slice_alpha(_t, float(i) / SEGS, _seed + i / 3))
	for i in SEGS + 1:
		var u := float(i) / SEGS
		var p := u * k
		var alpha := alphas[i]
		var half := w * sw.profile(p) * lerpf(0.45, 1.0, _soft(alphas, i)) * sw.head_cap(u) * 0.5
		var n := (point(p + 0.01) - point(p - 0.01)).normalized().orthogonal() * half
		var at := point(p)
		for j in row:
			var across: float = ACROSS[j]
			var c := FOAM if j < 2 else ink
			pts.append(at + n * front * (1.0 - 2.0 * across))
			uvs.append(Vector2(1.0 - k + p, across if front > 0.0 else 1.0 - across))
			cols.append(Color(c.r * br, c.g * br, c.b * br, alpha * lerpf(1.0, THIN[j], minf(bow * 2.0, 1.0))))
			if i > 0 and j > 0:
				var q := i * row + j
				idx.append_array([q - row - 1, q - row, q - 1, q - row, q, q - 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


const END_FADE := [0.2, 0.12, 0.18, 0.08, 0.2, 0.1, 0.16, 0.14]  ## 줄(결)마다 끝에서 마르는 길이 (마른 붓 갈라짐)
const BODY_TOP := [0.25, 0.28, 0.34, 0.33, 0.31, 0.29, 0.31, 0.34, 0.38, 0.39, 0.4, 0.4, 0.38, 0.41, 0.44, 0.5, 0.5, 0.5, 0.49, 0.51, 0.53, 0.57, 0.57, 0.57]
const BODY_BOT := [0.8, 0.79, 0.78, 0.78, 0.78, 0.78, 0.78, 0.78, 0.78, 0.79, 0.79, 0.8, 0.8, 0.81, 0.81, 0.8, 0.79, 0.79, 0.78, 0.78, 0.77, 0.76, 0.75, 0.74]
const FOAM_TOP := [0.76, 0.75, 0.72, 0.69, 0.7, 0.71, 0.71, 0.68, 0.67, 0.65, 0.62, 0.6, 0.56, 0.51, 0.49, 0.38, 0.3, 0.13, 0.13, 0.09, 0.1, 0.1, 0.19, 0.24]
const FOAM_BOT := [0.81, 0.81, 0.81, 0.8, 0.82, 0.85, 0.87, 0.86, 0.87, 0.89, 0.93, 0.95, 0.94, 0.91, 0.9, 0.91, 0.95, 0.96, 0.94, 0.92, 0.88, 0.82, 0.76, 0.73]


## 칠해진 띠의 위끝·아래끝 (열 24개 표, 사이는 이어서)
static func band(top: Array, bot: Array, x: float) -> Vector2:
	var f := clampf(x, 0.0, 1.0) * (top.size() - 1)
	var a := int(f)
	var b := mini(a + 1, top.size() - 1)
	return Vector2(lerpf(top[a], top[b], f - a), lerpf(bot[a], bot[b], f - a))


func _draw_crescent(k: float) -> void:
	var br := sw.ink(_t) * sw.bright_k
	var e := 1.0
	if fly_t > 0.0:
		e = clampf((_t - fly_t0) / fly_t, 0.0, 1.0)
		e = 1.0 - (1.0 - e) * (1.0 - e)
	var front := _arc_now()
	var rc := crescent_rc(arc_r, cres_chord)
	var chord := cres_chord * lerpf(cres_chord0_k, 1.0, e)
	var phi := asin(minf(chord * 0.5 / rc, 0.9))
	var c0 := dir * (front - rc)  # 원호 중심: 앞날 가운데가 front에 닿는다
	var ortho := dir.orthogonal()
	var rows := END_FADE.size()
	var dry_k := clampf((_t - sw.draw - sw.hold) / maxf(sw.dry, 0.001), 0.0, 1.0)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var top: Array = BODY_TOP if cres_out <= 0.0 else FOAM_TOP
	var bot: Array = BODY_BOT if cres_out <= 0.0 else FOAM_BOT
	for i in SEGS + 1:
		var u := float(i) / SEGS
		var p := u * k
		var th := maxf(cres_th * sw.volume(_t) * pow(maxf(sin(PI * u), 0.0), cres_exp), 1.0)
		var ang := (p * 2.0 - 1.0) * phi * side  # 그어지는 만큼만 (왼 → 오)
		var radial := dir * cos(ang) - ortho * sin(ang)
		var tx := lerpf(cres_x0, cres_x1, p) if side > 0.0 else lerpf(cres_x1, cres_x0, p)
		var bd := band(top, bot, (tx - cres_x0) / (cres_x1 - cres_x0))
		var edge := minf(u, 1.0 - u)
		for j in rows:
			var across := float(j) / (rows - 1)
			var thr := 0.08 + 0.92 * (u * 0.8 + fposmod(sin(float(_seed + j * 7) * 12.9898) * 43758.5453, 1.0) * 0.2)  # 꼬리에서 결마다 다른 길이로 밀려오며 마른다
			var a := 1.0 if dry_k <= 0.0 else clampf((thr - dry_k) / 0.25, 0.0, 1.0)
			var r := rc + cres_out - th * across
			pts.append(c0 + radial * r)
			uvs.append(Vector2(tx, lerpf(bd.x, bd.y, across)))
			var thin: float = cres_thin[mini(int(across * (cres_thin.size() - 1) + 0.5), cres_thin.size() - 1)]
			var dry := clampf(edge / END_FADE[j], 0.0, 1.0)
			cols.append(Color(br, br, br, a * thin * dry))
			if i > 0 and j > 0:
				var q := i * rows + j
				idx.append_array([q - rows - 1, q - rows, q - 1, q - rows, q, q - 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 33 붓획 재료로 줄 하나: 같은 거리의 원호 (양 끝 부채 끝, 불룩한 쪽 앞)에 29의 흰 물결 결 띠, 번갈아 왼→오·오→왼.
static func row(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, keep: float) -> void:
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	sw.hold = clampf(keep * 0.5, 0.05, 0.2)  # 앞 두세 줄만 함께 남고 꼬리부터 마른다 (막타 전에 다 사라짐)
	sw.dry = 0.18
	var sgn := 1.0 if j % 2 == 0 else -1.0
	var d := YiCrescentFx.row_d(s, l, dir, j, r)
	var bend := lerpf(l.row_bend.x, l.row_bend.y, float(j) / maxf(r - 1, 1)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var at := center + dir.orthogonal() * l.row_shift * sgn
	var half := deg_to_rad(s.cone_deg) * 0.5
	if s.is_line():  # 긴 칼바람: 맞는 폭(가까운 줄도 line_min_w)과 띠 두께 배를 그림도 따른다
		half = maxf(half, asin(minf(l.line_min_w * 0.5 / maxf(d, 1.0), 1.0)))
		bend *= l.line_bend_k
	var tilt := deg_to_rad(l.row_tilt) * sgn
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.spawn(ctx, s.look.streak_tex, sw, at, dir, sgn, d, 1.0, bend, tilt)
		if n:
			n.arc_half = half
			n.arc_r = d - bend * 0.35
			n._t = age)


## 33 막타: 순신 앞에서 확 그어져(row_draw 쯤) 짧은 숨 뒤 길이 끝(= 앞날)까지 날아가며 부채 폭이 같은 각으로 넓어지고, 꼬리부터 마른다.
static func last(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, hit_in: float, size: float, side: float) -> void:
	var f := YiFinisherFrame.get_default()
	var sw := f.swing_final.duplicate() as SwingStripData
	sw.draw = 0.12
	sw.peak_at = 1.0
	sw.hold = l.fly_gap + l.fly_time + 0.06
	sw.dry = 0.28
	var big := side > 0.0
	var width := l.last_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * (1.0 if big else 0.6)
	var reach := s.radius * size
	var lead := sw.draw + l.fly_gap + l.fly_time  # 그어지기 시작부터 앞날이 닿을 때까지
	YiCrescentFx._at(ctx, lead, hit_in, func(_parent: Node, age: float) -> void:
		var chord := 2.0 * reach * sin(deg_to_rad(s.cone_deg) * 0.5)
		var foam := sw.duplicate() as SwingStripData  # 앞날: 줄과 같은 은백 물결 한 획, 앞날에서 바깥으로 9px만 (먼저 만들어야 몸 위에 그려진다: 나중 것이 아래로 들어간다)
		_fly(ctx, s, l, s.look.streak_tex, foam, center, dir, side, reach, width * 0.44, 9.0, age, chord, 0.45, 0.02, 0.98, [1.0])
		_fly(ctx, s, l, s.look.final_stroke_tex, sw, center, dir, side, reach, width, 0.0, age, chord, 0.75, 0.14, 0.72, [1.0, 0.95, 0.9, 0.85])
		spray(ctx, center, dir, reach, chord, maxf(sw.draw + l.fly_gap + l.fly_time - age, 0.0)))


static func _fly(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, tex: Texture2D, sw: SwingStripData, center: Vector2, dir: Vector2,
		side: float, reach: float, th: float, out: float, age: float, chord: float, ex: float, x0: float, x1: float, thin: Array) -> void:
	var n := YiBowStroke.spawn(ctx, tex, sw, center, dir, side, reach, 1.0, th)
	if n == null:
		return
	n.cres_th = th
	n.cres_exp = ex
	n.cres_out = out
	n.cres_x0 = x0
	n.cres_x1 = x1
	n.cres_thin = thin
	n.cres_chord = chord
	n.arc_half = deg_to_rad(s.cone_deg) * 0.5
	n.arc_r = reach  # 앞날이 길이 끝(= 부채 맨 앞)에 닿는다
	n.fly_r0 = minf(maxf(reach * l.fly_start_k, 90.0 + th), reach)  # 안쪽 가장자리가 순신 몸 둘레 90px 밖에서 시작
	n.fly_half0 = n.arc_half
	n.fly_t0 = sw.draw + l.fly_gap
	n.fly_t = l.fly_time
	n._t = age
	var fly_left := maxf(n.fly_t0 + n.fly_t - age, 0.0)
	var z := n.z_index
	var rel := n.z_as_relative
	n.z_as_relative = false
	n.z_index = 2  # 날아가는 동안 적(0) 위, 순신(시전 6)보다는 아래. 끝에 닿으면 원래 층
	n.get_tree().create_timer(fly_left, false).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.z_index = z
			n.z_as_relative = rel)


## 앞날 원호 반지름: 보통 min(길이, 360). 넓게 벌린 부채(현이 크면)는 양끝이 그림 밖으로 안 나가게 반지름을 키운다 (현/2 ≤ 0.9 r).
static func crescent_rc(reach: float, chord: float) -> float:
	return maxf(minf(reach, 360.0), chord * 0.5 / 0.9)


## 막타 초승달 앞날의 좌표 (영웅 기준, dir 쪽이 +x): [가운데 앞 거리, 왼끝, 오른끝]. 반지름 min(길이, 360) 원호, 현 chord.
static func crescent_front(reach: float, chord: float) -> Array:
	var rc := crescent_rc(reach, chord)
	var x := chord * 0.5
	var back := rc - sqrt(maxf(rc * rc - x * x, 0.0))
	return [reach, Vector2(reach - back, -x), Vector2(reach - back, x)]


## 끝에서 터지는 물방울: 초승달 앞날을 따라 몇 군데 (29의 먹물 방울 그대로, 물빛).
static func spray(ctx: SkillContext, center: Vector2, dir: Vector2, reach: float, chord: float, delay: float) -> void:
	if Feedback.instance == null or Feedback.instance.kill_fx == null:
		return
	var rc := crescent_rc(reach, chord)
	TickDelay.after(ctx.player, delay, func() -> void:
		if ctx.stopped or Feedback.instance == null or Feedback.instance.kill_fx == null:
			return
		for k in 5:
			var x := (float(k) / 4.0 * 2.0 - 1.0) * chord * 0.5
			var at := center + dir * (reach - (rc - sqrt(maxf(rc * rc - x * x, 0.0)))) + dir.orthogonal() * x
			Feedback.instance.kill_fx.drops(at, dir.rotated(x / maxf(chord, 1.0) * 0.8), 4, Color(0.78, 0.9, 1.0), 0.9, 1.0))
