class_name YiBowStroke
extends Node2D
## 휜 칼 획 (울돌목 넓게, 32): 벌어진 부채를 따라 앞으로 휜 붓 획 하나. 굵기·그어짐·마름은 순신 칼 띠 값(SwingStripData) 그대로이고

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
var arc_half := 0.0
var arc_r := 0.0
var fly_r0 := 0.0
var fly_t0 := 0.0
var fly_t := 0.0
## 34 초승달 (cres_th > 0): 29의 붓 그림을 위아래 윤곽까지 통째로 원호를 따라 휘기만 한다 (띠로 펴거나 굵기로 누르지 않음). 그림 위 = 바깥 = 앞날.
var cres_th := 0.0  ## 그림 전체 높이 px
var cres_ride := true  ## 물마루 머리가 긋는 끝을 타고 간다 (wave_strip). false = 제자리에 그어짐 (kalbaram_final_b)
var cres_head := 0.0  ## 긋기 시작하는 뭉툭한 머리를 가늘고 마르게 푸는 길이 몫 (0 = 그대로)
var cres_shade := Color(0, 0, 0, 0)  ## 밑 먹 그림자 (29 streak_shadow)
var cres_shade_k := 1.35
var cres_dry := 0.25  ## 안쪽·끝으로 갈수록 결이 끊기는 정도
var cres_strands := 8  ## 결 가닥 수
var cres_seed := 3
var cres_mul := 1.0  ## 묵은 줄일수록 옅게 (잔 칼 줄: 새 줄 100% → 78% → 56%)
var cres_ratio := 0.528  ## 반지름 / 현 (막타 3번: 285 / 540). 넓게 벌려도 휨의 비율은 그대로
var cres_chord := 550.0
var cres_lead := 0.0  ## 그림 위쪽 빈 칸만큼 앞으로 (굵기의 몫): 보이는 앞날이 맞는 앞날에 닿게
var _ctx: SkillContext
var _cut := 0.0  ## 그만둔 뒤 지난 초
var cres_chord0_k := 0.7  ## 날아가기 시작할 때 현 길이 몫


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


const EXIT_V := 2000.0  ## 다 채움 막타가 길이 끝을 지난 뒤 화면 밖으로 나가는 빠르기 (px/초, 점점 빨라진다)
var exit_px := 0.0  ## 길이 끝(arc_r) 너머로 더 나갈 거리


func _arc_now() -> float:
	if fly_t <= 0.0:
		return arc_r
	if exit_px > 0.0 and _t > fly_t0 + fly_t:
		var x := _t - fly_t0 - fly_t
		return arc_r + minf(EXIT_V * x * (1.0 + 3.0 * x), exit_px)
	var k := clampf((_t - fly_t0) / fly_t, 0.0, 1.0)
	return lerpf(fly_r0, arc_r, pow(k, 1.6))  # 처음 천천히 뜨고 끝에서 가장 빠르게 (닿는 틀 = 맞는 틀)


func _process(delta: float) -> void:
	if _cut > 0.0 or (_ctx != null and (_ctx.stopped or not is_instance_valid(_ctx.player) or _ctx.player.is_dead())):  # 그만둔 기술(쓰러짐·구역 넘기): 피해가 없으니 그 자리에서 곧 마른다
		_cut += delta
		cres_mul *= maxf(1.0 - _cut / 0.15, 0.0)
	else:
		_t += delta
	if _t >= sw.life() or _cut >= 0.15:
		queue_free()
		return
	queue_redraw()
	for c in get_children():  # 밑 그림자 층
		(c as CanvasItem).queue_redraw()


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
		_draw_crescent(k, false, self)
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


const ROWS := 12  ## 굵기 방향 마디
static var _idx := PackedInt32Array()  ## 초승달 그물 순서 (늘 같아 한 번만 만든다)


static func _grid() -> PackedInt32Array:
	if _idx.is_empty():
		for i in range(1, SEGS + 1):
			for j in range(1, ROWS):
				var o := i * ROWS + j
				_idx.append_array([o - ROWS - 1, o - ROWS, o - 1, o - ROWS, o, o - 1])
	return _idx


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


## 밑 먹 그림자: 붓 재질은 알파를 옅기가 아니라 번져 사라짐으로 읽어 새까맣게 나온다 → 재질 없는 아이 층(획 뒤)에 29처럼 옅게.
const SHADE_K := 0.4  ## 29는 맞기 0.27초 전부터 옅어지기 시작해, 획이 다 그어졌을 때 처음 진하기의 0.3~0.4배만 남아 보였다


func _add_shade() -> void:
	var c := Node2D.new()
	c.show_behind_parent = true
	add_child(c)
	c.draw.connect(func() -> void:
		var k := sw.shown(_t)
		if k > 0.001:
			_draw_crescent(k, true, c))


func _draw_crescent(k: float, shade: bool, on: CanvasItem) -> void:
	var br := sw.ink(_t) * sw.bright_k
	var e := pow(clampf((_t - fly_t0) / fly_t, 0.0, 1.0), 1.6) if fly_t > 0.0 else 1.0
	var sc := lerpf(cres_chord0_k, 1.0, e)  # 날아가며 모양이 그대로 커진다 (반지름·현·굵기 같은 비율)
	var chord := cres_chord * sc
	var rc := maxf(chord * cres_ratio, chord * 0.5 / 0.9)
	var phi := asin(minf(chord * 0.5 / rc, 0.9))
	var c0 := dir * (_arc_now() - rc + cres_lead * cres_th * sc)  # 원호 중심: 앞날 가운데가 앞 끝에 닿는다
	var ortho := dir.orthogonal()
	var dry_k := clampf((_t - sw.draw - sw.hold) / maxf(sw.dry, 0.001), 0.0, 1.0)
	var th := minf(cres_th * sc * sw.volume(_t), rc * 0.8)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var dim := cres_shade.a * SHADE_K * (1.0 - clampf(_t / sw.life(), 0.0, 1.0))
	var w := th * (cres_shade_k if shade else 1.0)
	var top := rc + (w - th) * 0.5  # 그림자는 획 둘레로 고르게 (29와 같게)
	for i in SEGS + 1:
		var u := float(i) / SEGS
		var p := u * k
		var ang := (p * 2.0 - 1.0) * phi * side
		var radial := dir * cos(ang) - ortho * sin(ang)
		var q := smoothstep(0.0, 1.0, clampf(p / cres_head, 0.0, 1.0)) if cres_head > 0.0 else 1.0
		for j in ROWS:
			var v := float(j) / (ROWS - 1)
			var thr := 0.08 + 0.92 * (u * 0.8 + fposmod(sin(float(_seed + j * 7) * 12.9898) * 43758.5453, 1.0) * 0.2)  # 꼬리부터 결마다 다른 길이로 마른다
			var a := 1.0 if dry_k <= 0.0 else clampf((thr - dry_k) / 0.25, 0.0, 1.0)
			var need := cres_dry * (0.25 + 0.75 * v) + 0.6 * (1.0 - q)
			a *= cres_mul * (1.0 if need <= 0.0 else clampf((_vn(v, p, cres_strands, 5, cres_seed) - need + 0.18) / 0.18, 0.0, 1.0))
			pts.append(c0 + radial * (top - w * lerpf(0.6, v, lerpf(0.15, 1.0, q))))
			uvs.append(Vector2(1.0 - k + p if cres_ride else p, v))
			cols.append(Color(cres_shade, dim * a) if shade else Color(br, br, br, a))
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _grid(), pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 잔 칼 물결 한 획의 높이 px: 29의 값(20 × 2.4~4.0)을 장마다.
static func wave_px(s: BladeStormSkill) -> float:
	return GrowthStep.k(s.look.crescent.wave_px, s.vfx_level, 48.0)


## 초승달 한 장. wave = 잔 칼 물결(wave_strip), 아니면 막타 큰 획(kalbaram_final_b).
static func crescent(ctx: SkillContext, s: BladeStormSkill, sw: SwingStripData, center: Vector2, dir: Vector2, p_side: float, th: float, chord: float, front: float, wave: bool) -> YiBowStroke:
	var d := sw.duplicate() as SwingStripData
	if wave:  # 29와 같은 밝기 (정점 더 밝힘 없음)와 밑 먹 그림자
		d.bright_k = s.look.streak_bright
		d.ink_peak = 0.0
	var n := YiBowStroke.spawn(ctx, s.look.streak_tex if wave else s.look.final_stroke_tex, d, center, dir, p_side, front, 1.0, th)
	if n == null:
		return null
	n.cres_th = th
	n._ctx = ctx
	n.cres_ride = wave
	n.cres_lead = 0.0 if wave else s.look.crescent.final_lead
	n.cres_head = 0.0 if wave else 0.28
	n.cres_shade = s.look.streak_shadow if wave else Color(0, 0, 0, 0)
	n.cres_shade_k = s.look.streak_shadow_size
	if n.cres_shade.a > 0.0:
		n._add_shade()
	n.cres_chord = chord
	n.cres_dry = 0.0
	n.cres_chord0_k = 1.0
	n.arc_half = 0.1
	n.arc_r = front
	return n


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
	var sgn := 1.0 if YiCrescentFx.ltr(l, j, dir) else -1.0  # 긋는 쪽 = 칼끝 표 (side +1 = 몸 기준 왼→오)
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.crescent(ctx, s, sw, mid, fwd, sgn, wave_px(s), chord, sag, true)
		if n == null:
			return
		n.cres_seed = 12 + j
		n._t = age
		_recent = _recent.filter(func(o: Variant) -> bool: return is_instance_valid(o) and (o as Node).is_inside_tree())
		for q in _recent.size():  # 뒤에서부터 q째 줄
			var o: YiBowStroke = _recent[_recent.size() - 1 - q]
			if q < 2:
				o.cres_mul = [0.78, 0.56][q]
				o.cres_dry = 0.1 * (q + 2)
			else:
				o._t = maxf(o._t, o.sw.draw + o.sw.hold)  # 그 앞 줄은 지금부터 결대로 마른다
		_recent.append(n))


## 33 막타: 순신 앞에서 확 그어져(row_draw 쯤) 짧은 숨 뒤 길이 끝(= 앞날)까지 날아가며 부채 폭이 같은 각으로 넓어지고, 꼬리부터 마른다.
static func last(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, hit_in: float, size: float, side: float) -> void:
	var f := YiFinisherFrame.get_default()
	var sw := f.swing_final.duplicate() as SwingStripData
	sw.draw = 0.12
	sw.peak_at = 1.0
	var big := side > 0.0
	var out := BladeLineFly.exit_px(ctx, s, center, dir) if big else 0.0  # 다 채움: 길이 끝 너머 화면 밖까지
	if big:
		ctx.set_meta(BladeLineFly.EXIT_META, out)
	sw.hold = l.fly_gap + l.fly_time + 0.06 + (0.4 if out > 0.0 else 0.0)
	sw.dry = 0.28
	var reach := s.radius * size
	var lead := sw.draw + l.fly_gap + l.fly_time  # 그어지기 시작부터 앞날이 닿을 때까지
	YiCrescentFx._at(ctx, lead, hit_in, func(_parent: Node, age: float) -> void:
		var chord := 2.0 * reach * sin(deg_to_rad(s.cone_deg) * 0.5)
		var th := l.final_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * (1.0 if big else 0.6)
		_fly(ctx, s, l, sw, center, dir, side, reach, age, chord, th, out)
		BladeLineFly.spray(ctx, center, dir, reach, chord, maxf(sw.draw + l.fly_gap + l.fly_time - age, 0.0)))


static func _fly(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, sw: SwingStripData, center: Vector2, dir: Vector2,
		side: float, reach: float, age: float, chord: float, th: float, out := 0.0) -> void:
	var n := crescent(ctx, s, sw, center, dir, side, th, chord, reach, false)  # 앞날이 길이 끝(= 부채 맨 앞)에 닿는다
	if n == null:
		return
	n.cres_chord0_k = 0.38
	n.arc_half = deg_to_rad(s.cone_deg) * 0.5
	var c0 := n.cres_chord * n.cres_chord0_k  # 시작 모양의 처짐 + 70px (양끝이 순신 앞에서 시작해 감싸지 않게)
	var r0 := crescent_rc(reach, c0)
	n.fly_r0 = minf(r0 * (1.0 - cos(asin(minf(c0 * 0.5 / r0, 0.9)))) + 95.0 + 70.0 * maxf(-dir.y, 0.0), reach)  # 위를 볼 때는 몸 키만큼 더 앞
	n.fly_t0 = 0.0  # 멈춘 틀 없이 처음 보이는 틀부터 움직인다
	n.fly_t = sw.draw + l.fly_gap + l.fly_time
	n.exit_px = out
	n._t = age
	var fly_left := maxf(n.fly_t - age, 0.0) + (0.4 if out > 0.0 else 0.0)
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
