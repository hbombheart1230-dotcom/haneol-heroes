extends SetPiecePainter
## 오죽헌 꿈속 검은 용 그리기 (33): 움직임은 DreamDragonPlan. 몸·갈기·머리·오죽을 저마다 한 묶음으로 (삼각형 묶음 하나씩).
## 그림자와 중장·대장 둘레의 마디는 몸 아래 층, 나머지는 위 층 (이어진 띠라 층이 갈려도 자리는 같다).
## 붉은 예고 위에서는 (SetPieceReds) 몸은 몸 아래에서 옅어지고 오죽은 낮아진다: 이어진 몸을 줄이면 잘록해 보인다.

const BODY_CLEAR := 120.0
const HAIR_STEPS := 10
const STALK_STEPS := 8
const FINE := 3  # 마디 사이를 몇 조각으로 그리나
const STALK_KEY := 1000  # 붉은 예고 번호: 오죽 (몸은 마디 번호)

var d: DreamDragonSceneData
var plan: DreamDragonPlan
var _posed_at := INF
var _under := PackedByteArray()  # 마디마다 1 = 아래 층
var _head_under := false
var _pale := PackedFloat32Array()  # 마디마다 붉은 예고 위에서 남는 몫
var _ink := InkStrips.new()
var _roll := 0.0  # 머리의 위아래 뒤집힘 (-1..1)
var _goal := 1.0
var _rolled_at := INF
# 몸 띠: 줄마다 그림 자리·반폭·먹 농담은 늘 같아 한 번만 셈하고, 휜 자리는 때마다 한 번 셈해 그림자와 두 층이 나눠 쓴다 (35)
var _skin := PackedVector2Array()
var _half := PackedFloat32Array()
var _wash := PackedFloat32Array()
var _whole := PackedInt32Array()
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _shade := PackedColorArray()
var _size := Vector2.ZERO  # 처음 화면 크기: 오죽 뿌리는 땅에 (줌이 바뀌어도 안 미끄러지게)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as DreamDragonSceneData
	plan = DreamDragonPlan.new(d, sweep().strokes[0])
	_weave()


func begin() -> void:
	super()
	_posed_at = INF
	_rolled_at = INF
	_size = view().size
	plan.begin()


func paint(part: int) -> void:
	var u: float = show.u
	var a := 1.0 - smoothstep(d.fade.x, d.fade.y, u)
	if a <= 0.0:
		return
	reds.look()
	_place(u, a)
	if part != AllyShow.Part.FIRE:
		_body(_shade, Vector2(0, d.shadow_drop), -1)
		_bamboo(u, true)
		_body(_cols, Vector2.ZERO, 1)
		if _head_under:
			_head(u, a * _pale[0])
	if reds.tops(part):
		_bamboo(u, false)
		_body(_cols, Vector2.ZERO, 0)
		if not _head_under:
			_head(u, a * _pale[0])


func _place(u: float, a: float) -> void:
	if _posed_at == u:
		return
	_posed_at = u
	var v := view()
	plan.size = v.size
	var hero: Node2D = show.ev.host.player if show.ev.host else null
	plan.pose(u, hero.global_position - Vector2(0, d.hero_mid) - v.position if hero else Vector2(-9999, -9999))
	var bodies := leads()
	_under.resize(plan.spine.size())
	if hero and not bodies.is_empty() and not plan.crossing:  # 영웅은 둘레를 비우므로 층을 가르지 않는다 (사이에 낀 영웅 획에 몸이 토막 나 보이지 않게)
		bodies = bodies.slice(1)
	_pale.resize(plan.spine.size())
	for k in plan.spine.size():
		var at := plan.spine[k] + v.position
		_pale[k] = reds.squat(k, at, 0.0)
		_under[k] = 1 if reds.is_low(k) or near_lead(at, bodies, BODY_CLEAR) else 0
	_head_under = _under[0] == 1
	var way := smooth(plan.spine, FINE)
	var last := way.size() - 1
	for i in last + 1:
		var side := (way[maxi(i - FINE, 0)] - way[mini(i + FINE, last)]).normalized().orthogonal() * _half[i]
		_pts[i * 2] = way[i] + side
		_pts[i * 2 + 1] = way[i] - side
		var k := i / FINE
		var w := _wash[i]
		var c := Color(w, w, w, a * lerpf(_pale[k], _pale[mini(k + 1, _pale.size() - 1)], float(i % FINE) / FINE))
		_cols[i * 2] = c
		_cols[i * 2 + 1] = c
		c = Color(d.shadow_color, d.shadow_color.a * c.a)
		_shade[i * 2] = c
		_shade[i * 2 + 1] = c


## 때와 상관없는 몸 띠의 몫. 비늘은 머리에서 잰 거리로 이어 늘어나지 않는다.
func _weave() -> void:
	var last := (d.joints - 1) * FINE
	var step := d.body_len / last
	_pts.resize((last + 1) * 2)
	_cols.resize((last + 1) * 2)
	_shade.resize((last + 1) * 2)
	for i in last + 1:
		var t := float(i) / last
		var u := InkDragonFx.skin_u(i * step, d.skin_px / InkDragonFx.SKIN_RUN, step)
		_skin.append_array([Vector2(u, 0), Vector2(u, 1)])
		_half.append(plan.half(t))
		_wash.append(wash(t))
		if i > 0:
			var o := i * 2
			_whole.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])


## 등뼈를 따라 휜 몸. layer: -1 = 통째(그림자), 0 = 위 층 마디, 1 = 아래 층 마디.
func _body(cols: PackedColorArray, shift: Vector2, layer: int) -> void:
	var idx := _whole
	if layer >= 0 and _under.has(1 - layer):  # 층이 갈릴 때만 제 마디를 고른다
		idx = PackedInt32Array()
		for k in _under.size() - 1:
			if _under[k] == layer:
				idx.append_array(_whole.slice(k * FINE * 6, (k + 1) * FINE * 6))
		if idx.is_empty():
			return
	show._cv.draw_set_transform(view().position + shift)
	RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), idx, _pts, cols, _skin, PackedInt32Array(), PackedFloat32Array(), d.body_tex.get_rid())
	show._cv.draw_set_transform(Vector2.ZERO)
	show.stamps += 1


## 순수: 마디 사이마다 fine 조각 (마디는 그대로 지난다).
static func smooth(joints: PackedVector2Array, fine: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var last := joints.size() - 1
	for k in last:
		for f in fine:
			out.append(joints[k].cubic_interpolate(joints[k + 1], joints[maxi(k - 1, 0)], joints[mini(k + 2, last)], float(f) / fine))
	out.append(joints[last])
	return out


## 순수: 몸을 따라 짙었다 옅어지는 먹 (0 = 목, 1 = 꼬리).
static func wash(t: float) -> float:
	return 0.8 + 0.2 * sin(t * 17.0 + 1.6 * sin(t * 7.0) + 1.2)


## 머리: 갈기 → 머리 → 수염. 왼쪽을 볼 때는 위아래를 뒤집은 머리로 바뀐다: 갈기는 넘어가고, 머리는 곧장 아래를 보는 틀에 크기 그대로 바뀐다 (누르면 종잇장처럼 납작했다, 35).
func _head(u: float, a: float) -> void:
	var at := plan.spine[0] + view().position
	var now := tilt(plan, u, u - _rolled_at, _roll, _goal)
	_roll = now.x
	_goal = now.y
	_rolled_at = u
	var turn := Transform2D(plan.face.angle() + 0.13 * sin(u * 8.3), at)
	var xf := turn * Transform2D(Vector2(1, 0), Vector2(0, _roll if absf(_roll) > 0.08 else 0.08 * _goal), Vector2.ZERO)
	var k := d.head_width / 400.0
	_ink.open()
	for j in d.mane:  # 가닥마다 길이·때·흔들림이 다르다
		_hair(xf, Vector2(-60.0 - 6.0 * j, -70.0 + 154.0 * j / maxf(d.mane - 1, 1)) * k, 170.0 + 30.0 * (j * 3 % 5), 13.0, 0.35, u, j * 1.9, 7.0 + j * 0.8, 22.0, a)
	show.stamps += _ink.flush(show._cv, d.hair_tex)
	var w := d.head_width
	var h := w * d.head_tex.get_height() / d.head_tex.get_width()
	_ink.open()
	var flat := turn * upright(_roll)
	var head := flat.translated(plan.face * 40.0 * k)
	_ink.edge(head * Vector2(-0.62 * w, -0.52 * h), head * Vector2(-0.62 * w, 0.48 * h), 0.0, Color(1, 1, 1, a), false)
	_ink.edge(head * Vector2(0.38 * w, -0.52 * h), head * Vector2(0.38 * w, 0.48 * h), 1.0, Color(1, 1, 1, a), true)
	show.stamps += _ink.flush(show._cv, d.head_tex)
	_ink.open()
	for j in 2:
		_hair(flat, Vector2(118.0, -26.0 + 60.0 * j) * k, 250.0 - 35.0 * j, 4.5, 2.6, u, j * 2.4, 6.2 + j * 1.7, 46.0, a)
	show.stamps += _ink.flush(show._cv, d.hair_tex)


## 순수: 이번 틀의 (넘어간 정도, 넘어갈 쪽). 넘어가는 시간의 절반만큼 앞의 쪽을 봐서, 곧장 아래를 볼 때 가운데를 지난다 (돈 뒤 턱이 위로 간 채 남지 않는다). step < 0 = 처음.
static func tilt(p: DreamDragonPlan, u: float, step: float, roll: float, goal: float) -> Vector2:
	var soon := p.on(p.head_way(u + 1.0 / p.d.roll_rate)).x.normalized().x
	if step < 0.0:
		return Vector2.ONE * (1.0 if soon >= 0.0 else -1.0)
	if absf(soon) > 0.05:  # 곧장 내려오는 동안 오락가락하지 않게
		goal = signf(soon)
	return Vector2(move_toward(roll, goal, step * p.d.roll_rate), goal)


## 순수: 넘어가는 정도 roll(-1..1)일 때 머리의 위아래. 누르지 않고 가운데에서 한 번에 바뀐다.
static func upright(roll: float) -> Transform2D:
	return Transform2D(Vector2(1, 0), Vector2(0, 1.0 if roll >= 0.0 else -1.0), Vector2.ZERO)


## 갈기·수염 한 가닥: 뿌리는 머리에, 나머지는 머리가 지나온 길을 따라 늦게 흐른다.
func _hair(xf: Transform2D, root: Vector2, long: float, thick: float, flare: float, u: float, phase: float, hz: float, amp: float, a: float) -> void:
	var from := xf * root
	var side := plan.face.orthogonal() * -1.0
	var here := plan.on(plan.head_way(u)).origin
	var last := from
	for k in HAIR_STEPS + 1:
		var q := float(k) / HAIR_STEPS
		var back := plan.on(plan.head_way(u) - q * long).origin - here
		var p := from + back * 0.95 + side * (sin(u * hz - q * 5.0 + phase) * amp * q + root.y * xf.y.length() * _roll * flare * q)
		var dir := (last - p).normalized() if k > 0 else plan.face
		var w := thick * (lerpf(0.7, 1.0, q / 0.3) if q < 0.3 else lerpf(1.0, 0.12, (q - 0.3) / 0.7))
		_ink.edge(p + dir.orthogonal() * w, p - dir.orthogonal() * w, lerpf(0.95, 0.05, q), Color(d.hair_color, d.hair_color.a * a), k > 0)
		last = p


## 오죽 무더기: 뿌리는 땅에 박히고 위로 갈수록 휜다. 예고 처음에 붓이 올라가듯 자라고, 끝나면 걷힌다.
func _bamboo(u: float, under: bool) -> void:
	_ink.open()
	var v := view()
	var bodies := leads()
	for i in d.bamboo_at.size():
		var root := pin(i) + d.bamboo_at[i] * _size
		var short := reds.squat(STALK_KEY + i, root, d.bamboo_tall)
		if (reds.is_low(STALK_KEY + i) or near_lead(root, bodies, BODY_CLEAR, d.bamboo_tall)) != under:
			continue
		var grow := clampf((u + warn() - 0.03 * i) / 0.25, 0.0, 1.0)
		var gone := smoothstep(d.fade.x + 0.03 * i, d.fade.y, u)
		if grow <= 0.0 or gone >= 1.0:
			continue
		var tall := d.bamboo_tall * (0.85 + 0.3 * fposmod(i * 0.618034, 1.0)) * (1.0 - pow(1.0 - grow, 3.0)) * short
		var wide := tall * d.bamboo_tex.get_width() / d.bamboo_tex.get_height() * (0.5 if root.x > v.get_center().x else -0.5)
		var bend := plan.bend(i, u, root - v.position)
		var p := root
		for k in STALK_STEPS + 1:
			var t := float(k) / STALK_STEPS
			var ang := bend * pow(t, 0.6)
			var across := Vector2.from_angle(ang * 0.3) * wide  # 넓은 무더기라 가로 줄은 조금만 돌린다 (다 돌리면 밑동이 접혀 잘린 듯 보인다)
			_ink.edge(p - across, p + across, 1.0 - t, Color(1, 1, 1, 1.0 - gone), k > 0, true)
			p += Vector2(sin(ang), -cos(ang)) * tall / STALK_STEPS
	show.stamps += _ink.flush(show._cv, d.bamboo_tex)
