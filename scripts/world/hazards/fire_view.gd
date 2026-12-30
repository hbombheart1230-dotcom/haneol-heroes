class_name FireView
extends Node2D
## 들불·불붙은 갑판의 불 그림 (GrassFire가 다시 그릴 때 함께, 30): 칸 상태를 작은 표로 넘겨 불난 자리를 한 덩어리로 그리고 (ground_fire.gdshader),
## 그 위에 불길을 흩어 세운다 — 번지는 가장자리는 크게, 안쪽은 숯불과 낮은 불. 땅·불길·연기 모두 그리기 한 번. 그림만, 판정은 FireGrid.

const TUFTS := 5  ## 칸마다 불길 자리 수
const INNER := 0.40  ## 안쪽 낮은 불의 크기 (가장자리 = 1)
const COOL := 1.2  ## 꺼진 칸이 둘레의 숯을 붙들고 있는 초 (그림만)
const FRONT_WIDE := 92.0
const FRONT_TALL := 27.0
const LOOK := 0.15  ## 예고를 다시 살피는 간격 (초)
const LOOK_FAR := 300.0  ## 화면 밖 이만큼까지의 적을 본다 (px)
const LOOK_MAX := 6  ## 한 번에 살피는 예고 수
const LOOK_AT := [Vector2.ZERO, Vector2(-26, -26), Vector2(26, -26), Vector2(-26, 26), Vector2(26, 26)]

var fire: GrassFire
## 지난 그리기에서 재 자국을 그린 칸 수.
var ash_drawn := 0
var rings := 0  ## 불씨 예고 고리를 그린 수 (시험)
var art := FireArt.new()
## 칸마다 예고에 비켜 주는 정도 0~1, 불길마다 지금 크기 (-1 = 아직 안 붙음).
var quiet := PackedFloat32Array()
var heat := PackedFloat32Array()
var _open := PackedFloat32Array()  # 칸마다 왼·오른·위·아래가 트인 정도: 이웃이 붙거나 꺼질 때 불길 자리가 툭 튀지 않게 천천히
var _low := FireArt.new()
var _front: Node2D
var _warn: Node2D
var _seed := VfxRng.f()
var _front_on := false
var _clock := 0.0
var _last := 0.0
var hush := PackedByteArray()  ## 칸마다 지금 예고가 덮었나 (look이 적고 GrassFire가 데는 판정에 쓴다)
var _spot := PackedVector2Array()
var _first := PackedByteArray()  # 칸마다 꼭 서는 불길 (제비가 가장 큰 것)
var _blank := false
var _from := Vector2i.ZERO
var _size := Vector2i.ONE
var _cell := PackedInt32Array()  # 칸 번호 → 표 자리
var _img: Image
var _tex: ImageTexture


func _init(f: GrassFire) -> void:
	fire = f


func _ready() -> void:
	material = FireArt.material(fire.data.cell)
	_warn = Node2D.new()  # 불씨 예고 고리는 불길 위에 (타는 칸에 걸쳐도 보이게)
	_warn.z_as_relative = false
	_warn.draw.connect(_draw_ember)  # 그리기는 제 draw 때만 된다 (밖에서 부르면 엔진이 막아 고리가 안 보였다)
	add_child(_warn)
	_front = Node2D.new()
	_front.material = material
	_front.z_index = 1  # 영웅 발밑 앞쪽 불길만 (낮게)
	add_child(_front)
	_build()


## 표의 크기와 불길 자리 (칸 번호로만 정해져 판마다 같다).
func _build() -> void:
	var g := fire.grid
	var n := g.size()
	var c := fire.data.cell
	quiet.resize(n)
	hush.resize(n)
	heat.resize(n * TUFTS)
	heat.fill(-1.0)
	_open.resize(n * 4)
	_spot.resize(n * TUFTS)
	_cell.resize(n)
	_first.resize(n)
	if n == 0:
		return
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in g.at:
		lo = lo.min(p)
		hi = hi.max(p)
	_from = Vector2i((lo / c).floor()) - Vector2i.ONE  # 둘레 한 칸은 넘친 가장자리 몫
	_size = Vector2i((hi / c).floor()) + Vector2i(2, 2) - _from
	for i in n:
		var k := Vector2i((g.at[i] / c).floor()) - _from
		_cell[i] = k.y * _size.x + k.x
		for j in TUFTS:
			_spot[i * TUFTS + j] = spot(i, j, c)
			if lot(i, j) > lot(i, _first[i]):
				_first[i] = j
	_img = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	var m := material as ShaderMaterial
	m.set_shader_parameter("state_map", _tex)
	m.set_shader_parameter("map_from", Vector2(_from))


## 칸 i의 j번째 불길 밑동 (칸 가운데에서, 순수): 가로는 고루, 높이는 칸 안에서 제각각 — 옆 칸과 줄 서지 않는다.
static func spot(i: int, j: int, c: float) -> Vector2:
	var u := Vector2(sin(i * 12.9898 + j * 4.1) * 43758.5453, sin(i * 78.233 + j * 9.7) * 12543.123).posmod(1.0)
	return Vector2((j + 0.02 + 0.96 * u.x) / TUFTS - 0.5, u.y * 0.84 - 0.37) * c


## 그 불길의 제비 0~1 (순수): 안쪽에 설지, 얼마나 클지.
static func lot(i: int, j: int) -> float:
	return fposmod(sin(i * 39.346 + j * 17.13) * 24634.6345, 1.0)


func _process(delta: float) -> void:
	if fire.grid.burning <= 0 and not _front_on and fire.ember < 0:
		return
	_clock += delta
	_warn.z_index = Enemy.ai_data().telegraph_rim_z - 1 if fire.ember >= 0 and ally_over() else 0
	(material as ShaderMaterial).set_shader_parameter("t", _clock)
	_lick_feet()


## 아군 장면(기병·보병 …)이 지나가는 중인가: 그동안만 불씨 예고 고리를 그 그림 위로 올린다 (35: 말이 고리를 덮던 것). 평소에는 몸 아래 바닥.
func ally_over() -> bool:
	if fire.host == null:
		return false
	for c in fire.host.get_children():
		var ev := c as BattleEvent
		if ev and is_instance_valid(ev.show_node) and ev.show_node.active():
			return true
	return false


## GrassFire가 다시 그릴 때 (seen = 보이는 곳): 표를 새로 쓰고 땅·불길·연기를 다시 모은다.
func show_fire(seen: Rect2) -> void:
	var g := fire.grid
	var idle := g.burning <= 0 and fire.ember < 0 and g.ash_since >= fire.data.ash_fade
	if idle and _blank:  # 마른 풀뿐: 지난번에 이미 비웠다
		return
	_blank = idle
	var dt := clampf(_clock - _last, 0.0, 0.2)
	_last = _clock
	ash_drawn = 0
	var data := PackedByteArray()
	data.resize(_size.x * _size.y * 4)
	var touched := PackedByteArray()
	touched.resize(_size.x * _size.y)
	var tufts: Array = []
	var next := PackedInt32Array()
	for i in g.size():
		var on := g.state[i] == FireGrid.State.BURNING
		if not on and heat[i * TUFTS] >= 0.0:
			for j in TUFTS:
				heat[i * TUFTS + j] = -1.0
			quiet[i] = 0.0
		var px := _cell[i] * 4
		if on:
			data[px] = int(lerpf(128.0, 255.0, ebb(g.age[i], fire.data.burn_time, lot(i, 41))))  # 반 넘으면 타는 칸, 나머지는 아직 잘 타는 정도
			quiet[i] = move_toward(quiet[i], float(hush[i]), dt * 5.0)
			data[px + 3] = int(quiet[i] * 255.0)
		elif g.wet[i]:  # 젖기만 한 칸: 자국 없음
			continue
		elif g.state[i] == FireGrid.State.ASH:
			var k := GrassFire.ash_alpha(g.age[i], fire.data.ash_fade)
			if k <= 0.0:
				continue
			data[px + 2] = maxi(int(k * 255.0), 1)
			data[px] = int(89.0 * clampf(1.0 - g.age[i] / COOL, 0.0, 1.0))  # 막 꺼진 칸 (셰이더의 0.35 → 0)
		else:
			var part := g.smoke_part(i) if g.burning > 0 else -1.0
			if part < 0.0:
				continue
			data[px + 1] = maxi(int(part * 255.0), 1)
		if not seen.has_point(g.at[i]):
			continue
		_touch(touched, _cell[i])
		if on:
			_grow(i, dt, tufts)
		elif g.state[i] == FireGrid.State.ASH:
			ash_drawn += 1
		else:
			next.append(i)
	if _tex:
		_img.set_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, data)
		_tex.update(_img)
	for y in _size.y:
		for x in _size.x:
			if touched[y * _size.x + x]:
				art.ground((Vector2(_from + Vector2i(x, y)) + Vector2(0.5, 0.5)) * fire.data.cell, fire.data.cell)
	_raise(tufts, next)
	RenderingServer.canvas_item_clear(get_canvas_item())
	art.flush(self)
	_warn.queue_redraw()


## 그 칸과 둘레 여덟 칸에 땅을 그린다 (가장자리가 칸을 조금 넘으므로).
func _touch(mask: PackedByteArray, at: int) -> void:
	for y in [-_size.x, 0, _size.x]:
		mask[at + y - 1] = 1
		mask[at + y] = 1
		mask[at + y + 1] = 1


## 칸 i의 불길들: 가장자리에 가까운 자리는 크게, 안쪽은 드물고 낮게. 크기는 천천히 바뀐다 (이웃이 붙을 때 툭 바뀌지 않게).
func _grow(i: int, dt: float, out: Array) -> void:
	var g := fire.grid
	var c := fire.data.cell
	var side := [g.edge(i, Vector2i.LEFT), g.edge(i, Vector2i.RIGHT), g.edge(i, Vector2i.UP), g.edge(i, Vector2i.DOWN)]
	var on := clampf(0.6 + g.age[i] * 2.0, 0.0, 1.0) * lerpf(0.35, 1.0, ebb(g.age[i], fire.data.burn_time, lot(i, 41)))  # 데는 동안은 끝까지 불이 보인다
	var back := lot(i, 43)  # 가장자리 칸마다 불길이 함께 나아가고 물러선 정도
	var grand := lerpf(0.4, 1.2, lot(i, 47))  # 가장자리 칸마다 불의 키: 낮은 데와 솟는 데
	for q in 4:
		_open[i * 4 + q] = float(side[q]) if heat[i * TUFTS] < 0.0 else move_toward(_open[i * 4 + q], float(side[q]), dt * 0.9)
		if side[q] < 1.0:  # 이미 탄 쪽에는 큰 불이 서지 않는다: 속이 꺼진 뒤 불이 두 겹 테로 남지 않게 (37)
			side[q] = side[q] * 0.45
	for j in TUFTS:
		var s := _spot[i * TUFTS + j]
		var want := tuft_size(s / c, side, lot(i, j), j == _first[i]) * lerpf(1.0, 0.3, quiet[i])
		var k := i * TUFTS + j
		heat[k] = want if heat[k] < 0.0 else move_toward(heat[k], want, dt * 1.6)
		if heat[k] > 0.08:
			var size := heat[k] * on * lerpf(1.0, grand, clampf((heat[k] - INNER) / 0.3, 0.0, 1.0))
			var half := c * 0.5 - wide(size) * 0.42  # 트인 옆으로는 맞는 칸을 넘지 않게
			var ox := minf(_open[i * 4 + int(s.x > 0.0)] / 0.55, 1.0)
			var oy := minf(_open[i * 4 + 2 + int(s.y > 0.0)] / 0.55, 1.0)
			# 트인 쪽의 불길은 칸 너비를 다 쓰며 앞뒤로 흩어진다 (칸마다 함께 + 불길마다): 칸 줄을 따라 한 줄로 서지 않게 (33·34·37)
			s.x = lerpf(s.x, signf(s.x) * half * lerpf(-1.0, 1.0, back * 0.4 + lot(i, j + TUFTS) * 0.6), ox)
			s.y = lerpf(s.y, signf(s.y) * c * 0.42 * lerpf(-1.0, 1.0, back * 0.4 + lot(i, j + TUFTS * 2) * 0.6), oy)
			s = s.limit_length(lerpf(c, c * 0.38, minf(ox, oy)))  # 두 쪽이 트인 모서리는 둥근 선 안에
			out.append([g.at[i] + s, size, _seed + k * 0.37])


## 꺼져 갈 때 아직 잘 타는 정도 1 → 0 (순수): 칸마다 다른 때(꺼지기 0.5~4.5초 앞)부터 낮아져 군데군데 먼저 사그라든다 (37). 꺼지는 때와 데는 때는 그대로.
static func ebb(age: float, burn_time: float, luck: float) -> float:
	return clampf((burn_time - age) / lerpf(0.5, 4.5, luck), 0.0, 1.0)


static func wide(size: float) -> float:
	return lerpf(26.0, 66.0, size)


## 불길 하나의 크기 (순수): u = 칸 안 자리 (-0.5~0.5), side = 왼·오른·위·아래 가장자리 (FireGrid.edge), luck = lot, first = 안쪽에도 꼭 하나는 서는 불.
static func tuft_size(u: Vector2, side: Array, luck: float, first: bool = false) -> float:
	var near := 0.0
	near = maxf(near, float(side[0]) * smoothstep(0.05, -0.2, u.x))
	near = maxf(near, float(side[1]) * smoothstep(-0.05, 0.2, u.x))
	near = maxf(near, float(side[2]) * smoothstep(0.1, -0.15, u.y))
	near = maxf(near, float(side[3]) * smoothstep(-0.05, 0.2, u.y))
	return maxf(near * (0.6 + 0.7 * luck), INNER * (0.4 + 0.75 * luck) if luck > 0.8 or first else 0.0)


## 불길과 연기는 땅 다음에, 위쪽부터 (앞 불길이 뒤 불길을 덮게).
func _raise(tufts: Array, next: PackedInt32Array) -> void:
	tufts.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	for f: Array in tufts:
		var k: float = f[1]
		var small := FireArt.SMALL if k < 0.6 else 0
		art.flame(f[0], wide(k), FireArt.TALL * lerpf(0.12, 1.0, k), 1.0, FireArt.LEFT | FireArt.RIGHT | FireArt.FULL | small, f[2])
	for i in next:
		art.wisp(fire.grid.at[i] + _spot[i * TUFTS + 2] * 0.4 + Vector2(0.0, fire.data.cell * 0.12), fire.grid.smoke_part(i), i * 0.37)
	if fire.ember >= 0:  # 떨어지는 불씨: 꼬리를 끄는 불덩이
		var drop := fire.grid.at[fire.ember] + Vector2(0, -520.0 * (1.0 - fire.clock.warn_ratio()))
		art.flame(drop + Vector2(0, 14.0), 40.0, 96.0, 1.0, FireArt.LEFT | FireArt.RIGHT | FireArt.FULL, _seed)


## 적의 예고가 덮은 칸은 불이 낮아지고 숯불도 어두워진다: 예고의 붉은 모양이 먼저 읽히게.
## GrassFire가 LOOK초마다 부른다 (그림과 데는 판정이 같은 것을 본다).
func look(seen: Rect2) -> void:
	hush.fill(0)
	var shapes := warnings(seen)
	if shapes.is_empty():
		return
	var g := fire.grid
	for i in g.size():
		if g.state[i] == FireGrid.State.BURNING and seen.has_point(g.at[i]):
			hush[i] = int(covered(shapes, g.at[i]))


## 지금 화면에 그려진 예고의 모양들 (자리 → 안인가): 표시와 우두머리 먼저. 겨눔 줄뿐인 사격과 일부러 감춘 예고는 뺀다.
func warnings(seen: Rect2) -> Array[Callable]:
	var first: Array[Callable] = []
	var rest: Array[Callable] = []
	var sp := fire.host.spawner if fire.host else null
	if sp == null or not is_instance_valid(sp):
		return first
	var near := seen.grow(LOOK_FAR)
	for n in sp.get_children():
		if not (n is Node2D) or not near.has_point((n as Node2D).global_position):
			continue
		var e := n as Enemy
		var m := n as BossMark
		if m and m.shown_warning():
			first.append(m.contains)
		elif e and tells(e):
			(first if e.is_in_group(Enemy.BOSS_GROUP) else rest).append(e.attack.contains)
	first.append_array(rest)
	return first.slice(0, LOOK_MAX)


## 이 적이 바닥에 범위 예고를 그리고 있는가.
static func tells(e: Enemy) -> bool:
	var a := e.attack
	return a != null and a.state == EnemyAttack.State.WINDUP and not a.is_shoot() and not PilsalThreat.hides_tell(a) and not EnemyLeap.tell_hidden(e)


static func covered(shapes: Array[Callable], at: Vector2) -> bool:
	for s in shapes:
		for o: Vector2 in LOOK_AT:
			if s.call(at + o):
				return true
	return false


## 영웅이 데는 자리에 섰으면 발밑 앞쪽에 낮은 불길 한 줄 (발목까지: 몸은 안 가린다).
func _lick_feet() -> void:
	var p := fire.host.player if fire.host else null
	var on := p != null and is_instance_valid(p) and not p.is_dead() and fire.grid.burns_hero(p.global_position)
	if not on and not _front_on:
		return
	_front_on = on
	RenderingServer.canvas_item_clear(_front.get_canvas_item())
	if on:
		var f := front_row(p.global_position)
		_low.flame(f[0], f[1], FRONT_TALL, 1.0, FireArt.LEFT | FireArt.RIGHT, _seed)
		_low.flush(_front)


## 발 자리 앞 불길 [밑동 가운데, 너비]: 타는 칸 밖으로 나가지 않는다 (순수, 시험용).
func front_row(foot: Vector2) -> Array:
	var c := fire.data.cell
	var g := fire.grid
	var left := foot.x - FRONT_WIDE * 0.5
	var right := foot.x + FRONT_WIDE * 0.5
	if not g.burning_at(Vector2(left, foot.y)):
		left = floorf(foot.x / c) * c
	if not g.burning_at(Vector2(right, foot.y)):
		right = floorf(foot.x / c) * c + c
	var y := foot.y + 12.0
	if not g.burning_at(Vector2(foot.x, y)):
		y = floorf(foot.y / c) * c + c - 2.0
	return [Vector2((left + right) * 0.5, y), right - left]


## 불씨 예고: 떨어질 자리에 줄어드는 고리 (떨어지는 불덩이는 _raise가 불길과 한 묶음으로).
func _draw_ember() -> void:
	if fire.ember < 0:
		return
	rings += 1
	var p := fire.grid.at[fire.ember]
	var t := fire.clock.warn_ratio()
	var r := fire.data.ember_radius * (1.25 - 0.25 * t)
	var st := InkUiStyle.default()  # 반지름 r은 그대로: 붓 고리의 바깥이 r, 안쪽은 먹 번짐
	InkPaint.wash(_warn, p, r, Color(fire.data.ember_color, (0.08 + 0.12 * t) * st.wash_alpha_mult))
	InkPaint.ring(_warn, p, r, Color(fire.data.ember_color, (0.45 + 0.5 * t) * st.ring_alpha_mult))
