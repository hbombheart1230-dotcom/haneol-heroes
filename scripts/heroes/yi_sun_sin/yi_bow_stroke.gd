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
var cres_shade := Color(0, 0, 0, 0)  ## 밑 먹 그림자 (29 streak_shadow)
var cres_shade_k := 1.35
var cres_dry := 0.25  ## 안쪽·끝으로 갈수록 결이 끊기는 정도
var cres_strands := 8  ## 결 가닥 수
var cres_seed := 3
var cres_mul := 1.0  ## 묵은 줄일수록 옅게 (잔 칼 줄: 새 줄 100% → 78% → 56%)
var cres_ratio := 0.528  ## 반지름 / 현 (막타 3번: 285 / 540). 넓게 벌려도 휨의 비율은 그대로
var cres_sin := 0.9  ## 가장 둥글 때 반각의 사인 (1 = 온전한 반원, 번지는 바람 38)
var cres_tip := 0.0  ## 획 앞쪽 이 몫이 끝으로 갈수록 뾰족해진다 (긴 칼바람, 38)
var cres_root := 0.0  ## 그어지는 동안 떠난 쪽 이 몫이 붓끝처럼 가늘어진다: 그림의 가는 꼬리가 아직 안 나와 뭉툭하게 끊겨 보이던 것 (39)
var cres_thin := 0.0  ## 날아가며 얇아져 끝에서 남는 굵기 몫 (0 = 모양과 같은 비율로 커진다)
var cres_grow := Vector2.ZERO  ## 날아가며 [처음 굵기 몫, 다 굵어지는 날아간 몫] (y 0 = 안 씀, 긴 칼바람 막타 38)
var cres_chord := 550.0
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


const WAVE := preload("res://shaders/ink_wave.gdshader")
static var _wave_mat: ShaderMaterial


## 물결 초승달의 붓 재질 (획 안의 결·골과 마루·갈필, 37). 모두 하나를 같이 쓴다.
static func wave_material() -> ShaderMaterial:
	if _wave_mat == null:
		_wave_mat = ShaderMaterial.new()
		_wave_mat.shader = WAVE
		_wave_mat.set_shader_parameter(&"noise_tex", InkNoise.texture())
	return _wave_mat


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
var tex_from := 0.0  ## 띠 그림을 이 몫부터 쓴다 (물결 띠의 앞 절반은 실처럼 가늘다: 짧은 획은 굵은 몸만)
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
			uvs.append(Vector2(lerpf(tex_from, 1.0, 1.0 - k + p), across if front > 0.0 else 1.0 - across))
			cols.append(Color(c.r * br, c.g * br, c.b * br, alpha * cres_mul * lerpf(1.0, THIN[j], minf(bow * 2.0, 1.0))))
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
	var rc := maxf(chord * cres_ratio, chord * 0.5 / cres_sin)
	var phi := asin(minf(chord * 0.5 / rc, cres_sin))
	var c0 := dir * (_arc_now() - rc)  # 원호 중심: 앞날 가운데가 앞 끝에 닿는다
	var ortho := dir.orthogonal()
	var dry_k := clampf((_t - sw.draw - sw.hold) / maxf(sw.dry, 0.001), 0.0, 1.0)
	var tk := lerpf(cres_grow.x, 1.0, minf(e / cres_grow.y, 1.0)) if cres_grow.y > 0.0 else (lerpf(1.0, cres_thin, e) if cres_thin > 0.0 else sc)
	var th := minf(cres_th * tk * sw.volume(_t), rc * 0.8)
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
		var tw := w * YiStormRows.root_k(u, k, cres_root) * (1.0 - 0.85 * pow(clampf((u - 1.0 + cres_tip) / cres_tip, 0.0, 1.0), 1.6) if cres_tip > 0.0 else 1.0)
		for j in ROWS:
			var v := float(j) / (ROWS - 1)
			var thr := 0.08 + 0.92 * (u * 0.8 + fposmod(sin(float(_seed + j * 7) * 12.9898) * 43758.5453, 1.0) * 0.2)  # 꼬리부터 결마다 다른 길이로 마른다
			var a := 1.0 if dry_k <= 0.0 else clampf((thr - dry_k) / 0.25, 0.0, 1.0)
			var need := cres_dry * (0.25 + 0.75 * v)
			a *= cres_mul * (1.0 if need <= 0.0 else clampf((_vn(v, p, cres_strands, 5, cres_seed) - need + 0.18) / 0.18, 0.0, 1.0))
			pts.append(c0 + radial * (top - w * 0.5 + tw * (0.5 - v)))
			uvs.append(Vector2(1.0 - k + p, v))
			cols.append(Color(cres_shade, dim * a) if shade else Color(br, br, br, a))
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _grid(), pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 잔 칼 물결 한 획의 높이 px: 자료의 wave_px를 장마다.
static func wave_px(s: BladeStormSkill) -> float:
	return GrowthStep.k(s.look.crescent.wave_px, s.vfx_level, 48.0)


## 물결 초승달 한 장 (잔 칼 줄, 막타의 날아가는 흰 줄).
static func crescent(ctx: SkillContext, s: BladeStormSkill, sw: SwingStripData, center: Vector2, dir: Vector2, p_side: float, th: float, chord: float, front: float) -> YiBowStroke:
	var d := sw.duplicate() as SwingStripData
	d.bright_k = s.look.streak_bright  # 29와 같은 밝기 (정점 더 밝힘 없음)와 밑 먹 그림자
	d.ink_peak = 0.0
	var n := YiBowStroke.spawn(ctx, s.look.streak_tex, d, center, dir, p_side, front, 1.0, th)
	if n == null:
		return null
	n.material = wave_material()
	n.cres_th = th
	n._ctx = ctx
	n.cres_shade = s.look.streak_shadow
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
static var _recent: Array = []  ## 방금 그은 줄들 (새 줄부터 100% · 95% · 80%, 그 앞은 마르기 시작)


static func row(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float) -> void:
	var step := YiCrescentFx.charge_step(s, total)
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	sw.hold = YiStormRows.stay(s, l, j, r, t, total, l.row_stay.x * l.charge_stay[step])  # 뒤 줄이 남은 채 새 줄이 더 앞에 쌓인다 (또렷한 줄은 셋까지)
	sw.dry = l.row_stay.y * l.charge_stay[step]
	sw.swell.y = 0.85  # 마를 때 통째로 가늘어지지 않고 꼬리부터 (37)
	var seen := YiFinalWave.seen(ctx, center, dir)
	if s.is_line():
		_long(ctx, s, l, center, dir, j, r, t, total, sw, seen)
		return
	var g := YiStormRows.on_screen(s, l, center, dir, j, r, seen, YiFinalWave.across(ctx, dir))  # 맞는 자리 그대로: [시작, 끝]. 그림은 그 두 끝을 잇는 얇은 초승달, 화면 끝을 넘으면 안쪽에
	var a: Vector2 = g[0]
	var b: Vector2 = g[1]
	var mid := (a + b) * 0.5
	var chord := a.distance_to(b)
	var fwd := (b - a).orthogonal().normalized()
	if fwd.dot(dir) < 0.0:
		fwd = -fwd
	var rc := crescent_rc(0.0, chord)
	var sag := chord * float(g[2]) if g.size() > 2 else rc * (1.0 - cos(asin(minf(chord * 0.5 / rc, 0.9))))
	var sgn := 1.0 if YiCrescentFx.ltr(l, j, dir) else -1.0  # 긋는 쪽 = 칼끝 표 (side +1 = 몸 기준 왼→오)
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.crescent(ctx, s, sw, mid, fwd, sgn, wave_px(s) * l.charge_thick[step] * (l.spread_thick if s.side_cuts > 0 else 1.0), chord, sag)
		if n == null:
			return
		if ctx.has_meta(SynergyEcho.META_ECHO):
			YiStormRows.called(n, l)
		n.cres_seed = 12 + j
		n._t = age
		if g.size() > 2:  # 번지는 바람: 처짐에 맞는 휨 (반원까지)
			n.cres_sin = sin(2.0 * atan(2.0 * float(g[2])))
			n.cres_ratio = 0.5 / n.cres_sin
		_keep_three(n, s.side_cuts > 0, 1 if s.side_cuts > 0 else 2))


## 긴 칼바람의 한 줄 (37): 칼에서 앞으로 길게 뻗는 가는 획. 칼 쪽부터 그어지고 칼 쪽(꼬리)부터 마른다. 끝은 그때 맞는 거리까지.
static func _long(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float, sw: SwingStripData, seen: float) -> void:
	var th := l.long_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * l.charge_thick[YiCrescentFx.charge_step(s, total)]
	var p := YiStormRows.long_at(s, l, center, dir, j, r, t, total, seen, th)
	var a: Vector2 = p[0]
	var b: Vector2 = p[1]
	var bow: float = p[2]
	th = p[3]
	var chord := a.distance_to(b)
	var rc := chord * l.long_ratio
	var sag := rc - sqrt(rc * rc - chord * chord * 0.25)
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.crescent(ctx, s, sw, (a + b) * 0.5, (b - a).normalized().orthogonal() * bow, bow, th, chord, (sag + th) * 0.5)  # 굵기의 가운데가 줄 위에 (어느 쪽으로 휘어도 부채 끝이 같게)
		if n == null:
			return
		n.cres_ratio = l.long_ratio
		n.cres_tip = l.long_tip
		n.cres_seed = 12 + j
		n._t = age
		_keep_three(n, true))


## 또렷한 줄은 셋까지: 새 줄 100% · 95% · 80%, 그 앞은 마르기 시작 (clear = 새 줄 말고 또렷이 둘 줄 수, quick = 새 줄이 그어지는 동안 다 걷힌다).
static func _keep_three(n: YiBowStroke, quick: bool, clear := 2) -> void:
	_recent = _recent.filter(func(o: Variant) -> bool: return is_instance_valid(o) and (o as Node).is_inside_tree())
	var mine := _recent.filter(func(o: YiBowStroke) -> bool: return o._ctx == n._ctx)  # 겹친 다른 칼바람(동료·짝패)의 줄은 안 건드린다
	for q in mine.size():  # 뒤에서부터 q째 줄
		var o: YiBowStroke = mine[mine.size() - 1 - q]
		if q < clear:
			o.cres_mul = [0.95, 0.8][q]
			o.cres_dry = 0.1 * (q + 1)
		else:
			o._t = maxf(o._t, o.sw.draw + o.sw.hold)  # 그 앞 줄은 지금부터 결대로 마른다
			if quick:
				o.sw.dry = minf(o.sw.dry, o._t - o.sw.draw - o.sw.hold + 0.1)
	_recent.append(n)


static func crescent_rc(_reach: float, chord: float) -> float:
	return maxf(chord * 0.528, chord * 0.5 / 0.9)
