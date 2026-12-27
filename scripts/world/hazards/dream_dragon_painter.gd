extends SetPiecePainter
## 오죽헌 꿈속 검은 용 그리기 (33): 움직임은 DreamDragonPlan. 몸·갈기·머리·오죽을 저마다 한 묶음으로 (삼각형 묶음 하나씩).
## 그림자와 영웅·중장·대장 둘레의 마디는 몸 아래 층, 나머지는 위 층 (이어진 띠라 층이 갈려도 자리는 같다).

const BODY_CLEAR := 120.0
const HAIR_STEPS := 10
const STALK_STEPS := 8

var d: DreamDragonSceneData
var plan: DreamDragonPlan
var _posed_at := INF
var _under := PackedByteArray()  # 마디마다 1 = 아래 층
var _head_under := false
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as DreamDragonSceneData
	plan = DreamDragonPlan.new(d, sweep().strokes[0])


func begin() -> void:
	super()
	_posed_at = INF
	plan.begin()


func paint(part: int) -> void:
	var u: float = show.u
	var a := 1.0 - smoothstep(d.fade.x, d.fade.y, u)
	if a <= 0.0:
		return
	_place(u)
	if part != AllyShow.Part.FIRE:
		_body(a, d.shadow_color, Vector2(0, d.shadow_drop), -1)
		_bamboo(u, true)
		_body(a, Color.WHITE, Vector2.ZERO, 1)
		if _head_under:
			_head(u, a)
	if part != AllyShow.Part.HULL:
		_bamboo(u, false)
		_body(a, Color.WHITE, Vector2.ZERO, 0)
		if not _head_under:
			_head(u, a)


func _place(u: float) -> void:
	if _posed_at == u:
		return
	_posed_at = u
	var v := view()
	plan.size = v.size
	var hero: Node2D = show.ev.host.player if show.ev.host else null
	plan.pose(u, hero.global_position - v.position if hero else Vector2(-9999, -9999))
	var bodies := leads()
	_under.resize(plan.spine.size())
	for k in plan.spine.size():
		_under[k] = 1 if near_lead(plan.spine[k] + v.position, bodies, BODY_CLEAR) else 0
	_head_under = _under[0] == 1


## 등뼈를 따라 휜 몸. layer: -1 = 통째(그림자), 0 = 위 층 마디, 1 = 아래 층 마디.
func _body(a: float, col: Color, shift: Vector2, layer: int) -> void:
	_open()
	var n := plan.spine.size()
	var o := view().position + shift
	for k in n:
		var t := float(k) / (n - 1)
		var dir := plan.spine[maxi(k - 1, 0)] - plan.spine[mini(k + 1, n - 1)]
		var side := dir.normalized().orthogonal() * plan.half(t)
		var c := Color(col, col.a * a)
		_edge(plan.spine[k] + o + side, plan.spine[k] + o - side, lerpf(d.body_uv.y, d.body_uv.x, t), c, k > 0 and (layer < 0 or _under[k - 1] == layer))
	_flush(d.body_tex)


## 머리: 갈기 → 머리 → 수염. 왼쪽을 볼 때는 위아래를 뒤집되 도는 동안 부드럽게 넘어간다.
func _head(u: float, a: float) -> void:
	var at := plan.spine[0] + view().position
	var roll := clampf(plan.face.x * 3.2, -1.0, 1.0)
	roll = signf(roll if roll != 0.0 else 1.0) * maxf(absf(roll), 0.42)
	var ang := plan.face.angle() + 0.13 * sin(u * 8.3)
	var xf := Transform2D(ang, at) * Transform2D(Vector2(1, 0), Vector2(0, roll), Vector2.ZERO)
	var k := d.head_width / 400.0
	_open()
	for j in d.mane:  # 가닥마다 길이·때·흔들림이 다르다
		_hair(xf, Vector2(-60.0 - 6.0 * j, -70.0 + 154.0 * j / maxf(d.mane - 1, 1)) * k, 170.0 + 30.0 * (j * 3 % 5), 13.0, 0.35, u, j * 1.9, 7.0 + j * 0.8, 22.0, a)
	_flush(d.hair_tex)
	var w := d.head_width
	var h := w * d.head_tex.get_height() / d.head_tex.get_width()
	_open()
	var head := xf.translated(plan.face * 40.0 * k)
	_edge(head * Vector2(-0.62 * w, -0.52 * h), head * Vector2(-0.62 * w, 0.48 * h), 0.0, Color(1, 1, 1, a), false)
	_edge(head * Vector2(0.38 * w, -0.52 * h), head * Vector2(0.38 * w, 0.48 * h), 1.0, Color(1, 1, 1, a), true)
	_flush(d.head_tex)
	_open()
	for j in 2:
		_hair(xf, Vector2(118.0, -26.0 + 60.0 * j) * k, 250.0 - 35.0 * j, 4.5, 2.6, u, j * 2.4, 6.2 + j * 1.7, 46.0, a)
	_flush(d.hair_tex)


## 갈기·수염 한 가닥: 뿌리는 머리에, 나머지는 머리가 지나온 길을 따라 늦게 흐른다.
func _hair(xf: Transform2D, root: Vector2, long: float, thick: float, flare: float, u: float, phase: float, hz: float, amp: float, a: float) -> void:
	var from := xf * root
	var side := plan.face.orthogonal() * -1.0
	var here := plan.on(plan.head_way(u)).origin
	var last := from
	for k in HAIR_STEPS + 1:
		var q := float(k) / HAIR_STEPS
		var back := plan.on(plan.head_way(u) - q * long).origin - here
		var p := from + back * 0.95 + side * (sin(u * hz - q * 5.0 + phase) * amp * q + root.y * xf.y.length() * signf(plan.face.x + 0.001) * flare * q)
		var dir := (last - p).normalized() if k > 0 else plan.face
		var w := thick * (lerpf(0.7, 1.0, q / 0.3) if q < 0.3 else lerpf(1.0, 0.12, (q - 0.3) / 0.7))
		_edge(p + dir.orthogonal() * w, p - dir.orthogonal() * w, lerpf(0.95, 0.05, q), Color(d.hair_color, d.hair_color.a * a), k > 0)
		last = p


## 오죽 무더기: 뿌리는 땅에 박히고 위로 갈수록 휜다. 예고 처음에 붓이 올라가듯 자라고, 끝나면 걷힌다.
func _bamboo(u: float, under: bool) -> void:
	_open()
	var v := view()
	var bodies := leads()
	for i in d.bamboo_at.size():
		var root := pin(i) + d.bamboo_at[i] * v.size
		if near_lead(root, bodies, BODY_CLEAR, d.bamboo_tall) != under:
			continue
		var grow := clampf((u + warn() - 0.03 * i) / 0.25, 0.0, 1.0)
		var gone := smoothstep(d.fade.x + 0.03 * i, d.fade.y, u)
		if grow <= 0.0 or gone >= 1.0:
			continue
		var tall := d.bamboo_tall * (0.85 + 0.3 * fposmod(i * 0.618034, 1.0)) * (1.0 - pow(1.0 - grow, 3.0))
		var wide := tall * d.bamboo_tex.get_width() / d.bamboo_tex.get_height() * (0.5 if root.x > v.get_center().x else -0.5)
		var bend := plan.bend(i, u, root - v.position)
		var p := root
		for k in STALK_STEPS + 1:
			var t := float(k) / STALK_STEPS
			var ang := bend * pow(t, 0.6)
			var across := Vector2.from_angle(ang) * wide
			_edge(p - across, p + across, 1.0 - t, Color(1, 1, 1, 1.0 - gone), k > 0, true)
			p += Vector2(sin(ang), -cos(ang)) * tall / STALK_STEPS
	_flush(d.bamboo_tex)


func _open() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 띠의 가로 한 줄 (p, q). joined면 앞 줄과 잇는다. at = 그림의 가로 몫 (upright면 세로 몫).
func _edge(p: Vector2, q: Vector2, at: float, col: Color, joined: bool, upright: bool = false) -> void:
	var o := _pts.size()
	_pts.append_array([p, q])
	_uvs.append_array([Vector2(0, at), Vector2(1, at)] if upright else [Vector2(at, 0), Vector2(at, 1)])
	_cols.append_array([col, col])
	if joined:
		_idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])


func _flush(tex: Texture2D) -> void:
	if _idx.is_empty() or tex == null:
		return
	RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	show.stamps += 1
