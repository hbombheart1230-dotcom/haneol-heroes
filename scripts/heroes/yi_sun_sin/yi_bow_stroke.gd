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
## 33 초승달 (cres_th > 0): 앞날을 원호에 고정하고 안쪽으로만 th·sin(πp)^exp 두껍다. 그림 x는 접지 않고 왼→오 한 번, 세로는 칠한 띠로 편다.
var cres_th := 0.0
var cres_exp := 0.75
var cres_out := 0.0  ## 앞날에서 바깥으로 나가는 px (은백 물결)
var cres_x0 := 0.14
var cres_x1 := 0.72
var cres_t0 := 0.14  ## 칠한 띠 표가 덮는 그림 x 범위
var cres_t1 := 0.72
var cres_dry := 0.25  ## 안쪽·끝으로 갈수록 결이 끊기는 정도
var cres_strands := 8  ## 결 가닥 수
var cres_seed := 3
var cres_mul := 1.0  ## 묵은 줄일수록 옅게 (잔 칼 줄: 새 줄 100% → 78% → 56%)
var cres_ratio := 0.528  ## 반지름 / 현 (막타 3번: 285 / 540). 넓게 벌려도 휨의 비율은 그대로
var cres_chord := 550.0
var cres_chord0_k := 0.7  ## 날아가기 시작할 때 현 길이 몫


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
	return arc_half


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


const ROWS := 24  ## 굵기 방향 마디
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


## 값 잡음 (마른 붓 결)
static func _vn(v: float, p: float, nv: int, np_: int, seed: int) -> float:
	var a := clampf(v, 0.0, 1.0) * nv
	var b := clampf(p, 0.0, 1.0) * np_
	var i := int(a)
	var j := int(b)
	var f := a - i
	var g := b - j
	f = f * f * (3.0 - 2.0 * f)
	g = g * g * (3.0 - 2.0 * g)
	return lerpf(lerpf(_h(i, j, seed), _h(i + 1, j, seed), f), lerpf(_h(i, j + 1, seed), _h(i + 1, j + 1, seed), f), g)


static func _h(i: int, j: int, seed: int) -> float:
	return fposmod(sin(float(i) * 127.1 + float(j) * 311.7 + float(seed) * 74.7) * 43758.5453, 1.0)


func _draw_crescent(k: float) -> void:
	var br := sw.ink(_t) * sw.bright_k
	var e := 1.0
	if fly_t > 0.0:
		e = clampf((_t - fly_t0) / fly_t, 0.0, 1.0)
		e = 1.0 - (1.0 - e) * (1.0 - e)
	var front := _arc_now()
	var sc := lerpf(cres_chord0_k, 1.0, e)  # 날아가며 모양이 그대로 커진다 (반지름·현·굵기 같은 비율)
	var chord := cres_chord * sc
	var rc := maxf(chord * cres_ratio, chord * 0.5 / 0.9)
	var phi := asin(minf(chord * 0.5 / rc, 0.9))
	var c0 := dir * (front - rc)  # 원호 중심: 앞날 가운데가 front에 닿는다
	var ortho := dir.orthogonal()
	var rows := ROWS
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
		var th := maxf(cres_th * sc * sw.volume(_t) * pow(maxf(sin(PI * p), 0.0), cres_exp), 0.5)
		var ang := (p * 2.0 - 1.0) * phi * side  # 그어지는 만큼만 (왼 → 오)
		var radial := dir * cos(ang) - ortho * sin(ang)
		var tx := lerpf(cres_x0, cres_x1, p) if side > 0.0 else lerpf(cres_x1, cres_x0, p)
		var bd := band(top, bot, (tx - cres_t0) / (cres_t1 - cres_t0))
		var end := absf(2.0 * p - 1.0)
		for j in rows:
			var across := float(j) / (rows - 1)
			var thr := 0.08 + 0.92 * (u * 0.8 + fposmod(sin(float(_seed + j * 7) * 12.9898) * 43758.5453, 1.0) * 0.2)  # 꼬리부터 결마다 다른 길이로 마른다
			var a := 1.0 if dry_k <= 0.0 else clampf((thr - dry_k) / 0.25, 0.0, 1.0)
			var need := cres_dry * (0.25 + 0.75 * across) + 0.55 * clampf((end - 0.62) / 0.38, 0.0, 1.0)  # 안쪽·양끝으로 갈수록 결이 끊겨 바닥이 비친다
			a *= cres_mul * clampf((_vn(across, p, cres_strands, 5, cres_seed) - need + 0.18) / 0.18, 0.0, 1.0)
			pts.append(c0 + radial * (rc + cres_out * sc - th * across))
			uvs.append(Vector2(tx, lerpf(bd.x, bd.y, across)))
			cols.append(Color(br, br, br, a))
			if i > 0 and j > 0:
				var q := i * rows + j
				idx.append_array([q - rows - 1, q - rows, q - 1, q - rows, q, q - 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 33 붓획 재료로 줄 하나: 같은 거리의 원호 (양 끝 부채 끝, 불룩한 쪽 앞)에 29의 흰 물결 결 띠, 번갈아 왼→오·오→왼.
static var _recent: Array = []  ## 방금 그은 줄들 (새 줄부터 100% · 78% · 56%, 그 앞은 마르기 시작)


static func row(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, keep: float) -> void:
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	sw.hold = clampf(keep * 0.5, 0.1, 0.2)  # 앞 두세 줄만 함께 남고 꼬리부터 마른다 (막타 전에 다 사라짐)
	sw.dry = 0.18
	var g := YiCrescentFx._row(s, l, center, dir, j, r)  # 맞는 자리 그대로: [시작, 끝, ..]. 그림은 그 두 끝을 잇는 얇은 초승달
	var a: Vector2 = g[0]
	var b: Vector2 = g[1]
	var mid := (a + b) * 0.5
	var chord := a.distance_to(b)
	var fwd := (b - a).orthogonal().normalized()
	if fwd.dot(dir) < 0.0:
		fwd = -fwd
	var rc := crescent_rc(0.0, chord)
	var sag := rc * (1.0 - cos(asin(minf(chord * 0.5 / rc, 0.9))))
	var th := maxf(lerpf(18.0, 30.0, float(j) / maxf(r - 1, 1)), 16.0)  # 시안 18 → 30, 겹침은 줄 수와 보이는 셋으로 막는다
	var sgn := (1.0 if (a - mid).dot(fwd.orthogonal()) > 0.0 else -1.0) * (1.0 if YiCrescentFx.ltr(l, j, dir) else -1.0)  # 긋는 쪽 = 칼끝 표
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		# 막타와 같은 그리기를 작게 (사용자 12-28): 은백 앞날(14) 아래 남색 몸(th), 한 획, 처음 0.1초는 마름 없이 양끝까지
		var pair: Array = []
		for e: Array in [[s.look.streak_tex, th * 0.7, 0.6, 4.0, 0.02, 0.98, 0.02, 0.98, 8, 4], [s.look.final_stroke_tex, th, 0.8, -1.0, 0.14, 0.72, 0.14, 0.72, 8, 3]]:
			var n := YiBowStroke.spawn(ctx, e[0], sw.duplicate() as SwingStripData, mid, fwd, sgn, sag, 1.0, e[1])
			if n == null:
				continue
			n.cres_th = e[1]
			n.cres_exp = e[2]
			n.cres_out = e[3]
			n.cres_x0 = e[4]
			n.cres_x1 = e[5]
			n.cres_t0 = e[6]; n.cres_t1 = e[7]
			n.cres_chord = chord; n.cres_dry = 0.0
			n.cres_strands = e[8]
			n.cres_seed = e[9] * 3 + j
			n.arc_half = 0.1
			n.arc_r = sag
			n.cres_chord0_k = 1.0
			n._t = age
			pair.append(n)
		_recent = _recent.filter(func(o: Variant) -> bool: return is_instance_valid(o) and (o as Node).is_inside_tree())
		for q in _recent.size():  # 줄마다 두 가닥 (뒤에서부터 q째 줄 = q / 2)
			var o: YiBowStroke = _recent[_recent.size() - 1 - q]
			if q / 2 < 2:
				o.cres_mul = [0.78, 0.56][q / 2]
				o.cres_dry = 0.1 * (q / 2 + 2)
			else:
				o._t = maxf(o._t, o.sw.draw + o.sw.hold)  # 그 앞 줄은 지금부터 결대로 마른다
		_recent.append_array(pair))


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
		var m := GrowthStep.k(l.thick_by_stage, s.vfx_level) * (1.0 if big else 0.6)
		# 막타 3번: 얇은 세 가닥 (위에서부터 은백 물결, 쪽빛, 안쪽 마른 쪽빛). 나중에 만든 것이 아래로 들어간다.
		_fly(ctx, s, l, s.look.streak_tex, sw, center, dir, side, reach, age, chord, [36.0 * m, 0.6, 7.0, 0.02, 0.98, 0.02, 0.98, 1.0, 0.15, 8, 4])
		_fly(ctx, s, l, s.look.final_stroke_tex, sw, center, dir, side, reach, age, chord, [30.0 * m, 0.8, -2.0, 0.14, 0.72, 0.14, 0.72, 0.98, 0.25, 8, 3])
		_fly(ctx, s, l, s.look.final_stroke_tex, sw, center, dir, side, reach, age, chord, [20.0 * m, 0.8, -40.0, 0.2, 0.7, 0.14, 0.72, 0.78, 0.45, 7, 9])
		spray(ctx, center, dir, reach, chord, maxf(sw.draw + l.fly_gap + l.fly_time - age, 0.0)))


static func _fly(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, tex: Texture2D, sw: SwingStripData, center: Vector2, dir: Vector2,
		side: float, reach: float, age: float, chord: float, g: Array) -> void:
	var n := YiBowStroke.spawn(ctx, tex, sw.duplicate() as SwingStripData, center, dir, side, reach, 1.0, g[0])
	if n == null:
		return
	n.cres_th = g[0]
	n.cres_exp = g[1]
	n.cres_out = g[2]
	n.cres_x0 = g[3]
	n.cres_x1 = g[4]
	n.cres_t0 = g[5]
	n.cres_t1 = g[6]
	n.cres_chord = chord * g[7]
	n.cres_dry = g[8]
	n.cres_strands = g[9]
	n.cres_seed = g[10]
	n.cres_chord0_k = 0.38
	n.arc_half = deg_to_rad(s.cone_deg) * 0.5
	n.arc_r = reach  # 앞날이 길이 끝(= 부채 맨 앞)에 닿는다
	var c0 := n.cres_chord * n.cres_chord0_k  # 시작 모양의 처짐 + 70px (양끝이 순신 앞에서 시작해 감싸지 않게)
	var r0 := crescent_rc(reach, c0)
	n.fly_r0 = minf(r0 * (1.0 - cos(asin(minf(c0 * 0.5 / r0, 0.9)))) + 95.0 + 70.0 * maxf(-dir.y, 0.0), reach)  # 위를 볼 때는 몸 키만큼 더 앞
	n.fly_t0 = 0.0  # 멈춘 틀 없이 처음 보이는 틀부터 움직인다
	n.fly_t = sw.draw + l.fly_gap + l.fly_time
	n._t = age
	var fly_left := maxf(n.fly_t - age, 0.0)
	var z := n.z_index
	var rel := n.z_as_relative
	n.z_as_relative = false
	n.z_index = 2  # 날아가는 동안 적(0) 위, 순신(시전 6)보다는 아래. 끝에 닿으면 원래 층
	n.get_tree().create_timer(fly_left, false).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.z_index = z
			n.z_as_relative = rel)


static func crescent_rc(_reach: float, chord: float) -> float:
	return maxf(chord * 0.528, chord * 0.5 / 0.9)


static func crescent_front(reach: float, chord: float) -> Array:
	var rc := crescent_rc(reach, chord)
	var x := chord * 0.5
	var back := rc - sqrt(maxf(rc * rc - x * x, 0.0))
	return [reach, Vector2(reach - back, -x), Vector2(reach - back, x)]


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
