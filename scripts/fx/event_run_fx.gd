class_name EventRunFx
extends Node2D
## 띠를 따라 달려 지나가는 적 (EventRunData, 36 징 돌격): 화면 밖에서 달려와 치는 틀에 첫째가 영웅 자리에 있고, 그대로 화면 밖으로 빠진다.
## 걸음은 시간이 아니라 나간 거리로 넘기고, 디딘 발은 땅에 박아 다리만 편다 (RunGait와 같은 셈, 이쪽은 앞모습). 몸은 적 그림·재질 그대로.
## 때려 잡는 적이 아니다: 적 무리에 들지 않고, 적·영웅 몸 아래로 지난다. 시뮬에는 없음. 그리기: 그림자 1 + 먼지 1 + 군사마다 1.

const EDGE := 130.0  ## 화면 밖으로 이만큼 나가야 사라진다
const OUT := 60.0  ## 나타날 때 화면 끝에서 이만큼 더 밖
const FOOT := 0.905  ## 칸 안 발 높이 (0~1)
const PUFFS := 40

var ev: BattleEvent
var d: EventRunData
var _live := false
var _go := false
var _struck := false
var _u := 0.0  ## 치는 때 = 0
var _way := Vector2.DOWN
var _mid := Vector2.ZERO  ## 첫째가 치는 틀에 있을 자리
var _bodies: Array[Body] = []
var _hurry := PackedFloat32Array()  ## 저마다 화면 밖에서 나오도록 빨라지는 배율
var _puffs: Array[Vector4] = []  # (x, y, 나온 때, 크기)
var _dust := SetPieceBatch.new()
var _shade := SetPieceBatch.new()


## 군사 하나의 몸: 적 재질이 칸 가운데를 0으로 보므로 제 노드에 칸 px로 그린다.
class Body extends Node2D:
	var tex: AtlasTexture
	var hip := 0.0  ## 칸 가운데에서 잰 엉덩이 높이 (칸 px)
	var foot := 1.0
	var lean := Vector2.ZERO  ## 발이 옮겨질 양 (칸 px)

	func _draw() -> void:
		if tex == null or tex.atlas == null:
			return
		var cell := tex.get_size()
		var box := Rect2(tex.margin.position - cell * 0.5, tex.region.size)
		var one := Vector2.ONE / tex.atlas.get_size()
		var p := PackedVector2Array()
		var uv := PackedVector2Array()
		for y: float in [box.position.y, clampf(hip, box.position.y, box.end.y), box.end.y]:
			var off := lean * maxf(y - hip, 0.0) / maxf(foot - hip, 1.0)
			for x: float in [box.position.x, box.end.x]:
				p.append(Vector2(x, y) + off)
				uv.append((tex.region.position + Vector2(x, y) - box.position) * one)
		var c := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4]), p, c, uv,
			PackedInt32Array(), PackedFloat32Array(), tex.atlas.get_rid())


static func make(e: BattleEvent) -> EventRunFx:
	if e.data.run == null or e.data.run.who == null or GameTime.clock.is_valid():
		return null
	var n := EventRunFx.new()
	n.ev = e
	n.d = e.data.run
	n.visible = false
	for i in n.d.men.size():
		var b := Body.new()
		b.material = EnemyLook.material_for(n.d.who)
		b.modulate = n.d.who.sprite_tint
		n._bodies.append(b)
		n.add_child(b)
	return n


func begin() -> void:
	_live = true
	_go = false
	_struck = false
	visible = false
	_puffs.clear()
	_way = Vector2.from_angle(ev.angle)
	_mid = ev.spots[0]


## 걸음 [칸, 발이 몸에서 앞으로 있을 거리(뜨면 0), 뜬 몫 0~1, 디딘 발 번호] (순수): s = 나간 거리 (크기 1 px).
static func gait(data: EventRunData, s: float) -> Array:
	var step := data.planted + data.flight
	var leg := posmod(floori(s / step), 2)
	var at := fposmod(s, step)
	var first := data.first.x if leg == 0 else data.first.y
	if at >= data.planted:
		return [first + 3, 0.0, sin(PI * (at - data.planted) / data.flight), leg]
	var c := mini(int(at / data.planted * 3.0), 2)
	return [first + c, data.planted * 0.5 - at, 0.0, leg]


## 군사 i가 때 u에 있을 자리 (순수). 치는 때(0)에 첫째가 mid.
static func place(data: EventRunData, mid: Vector2, way: Vector2, half: float, i: int, u: float, rush: float = 1.0) -> Vector2:
	var m := data.men[i]
	return mid + way * (m.y + data.speed * m.z * rush * u) + way.orthogonal() * half * 0.8 * m.x


## 군사 i가 나타나는 때(-lead)에 화면 view 밖에 있도록 빨라질 배율 (순수). 화면이 길거나 영웅이 아래쪽에 서도 허공에서 나타나지 않게.
static func hurry(data: EventRunData, mid: Vector2, way: Vector2, half: float, i: int, view: Rect2) -> float:
	var goal := place(data, mid, way, half, i, 0.0)
	var far := INF  # 치는 자리에서 달려온 쪽으로 화면을 벗어나기까지
	for a in 2:
		if absf(way[a]) > 0.001:
			far = minf(far, (goal[a] - (view.position[a] if way[a] > 0.0 else view.end[a])) / way[a])
	return maxf((far + OUT) / (data.speed * data.men[i].z * data.lead), 1.0)


func _process(delta: float) -> void:
	if not _live:
		return
	if ev.clock.warning():
		_u = -ev.clock.warn
	elif _struck:
		_u += delta
	else:  # 치지 않고 접혔다
		_end()
		return
	if _u < -d.lead:
		return
	if not _go:
		_set_off()
	if _u < 0.0:
		_chase(delta)
	_men()
	queue_redraw()


func _set_off() -> void:
	_go = true
	visible = true
	_hurry.clear()
	for i in _bodies.size():
		_hurry.append(hurry(d, _mid, _way, ev.data.half_width, i, ev.host.view_rect()) if ev.host else 1.0)


func strike() -> void:
	_struck = true
	_u = 0.0
	if not _go:
		_set_off()
	_men()
	queue_redraw()


func _end() -> void:
	_live = false
	_struck = false
	visible = false


## 영웅이 띠 안에서 움직이면 첫째가 그쪽으로 (조금 빨라지거나 늦어지며, 발은 그대로 박힌다).
func _chase(delta: float) -> void:
	var p := ev.host.player if ev.host else null
	if p == null or not is_instance_valid(p):
		return
	var off := p.global_position - ev.spots[0]
	var side := _way.orthogonal()
	var want := ev.spots[0] + _way * clampf(off.dot(_way), -ev.data.length * 0.4, ev.data.length * 0.4) \
		+ side * clampf(off.dot(side), -ev.data.half_width * 0.5, ev.data.half_width * 0.5)
	_mid = _mid.move_toward(want, d.follow * delta)


func _men() -> void:
	var sheet := d.who.sprite_sheet
	var row := sheet.dir_index(_way)
	var view := ev.host.view_rect().grow(EDGE) if ev.host else Rect2(_mid - Vector2.ONE * 9999.0, Vector2.ONE * 19998.0)
	var left := false
	_shade.open()
	for i in _bodies.size():
		var b := _bodies[i]
		var at := place(d, _mid, _way, ev.data.half_width, i, _u, _hurry[i])
		b.visible = view.has_point(at)
		left = left or b.visible or (at - view.get_center()).dot(_way) < 0.0
		if not b.visible:
			continue
		var k := d.who.sprite_scale * d.who.art_scale * d.men[i].w
		var g := gait(d, (at.dot(_way) / k) + i * 71.0)
		var cell := float(sheet.cell_size(sheet.anim_names.find("run")))
		b.position = at + d.who.sprite_offset * k / d.who.sprite_scale - Vector2(0.0, d.lift * k * float(g[2]))
		b.scale = Vector2.ONE * k
		b.tex = sheet.frame_texture("run", row, int(g[0]))
		b.hip = (d.hip - 0.5) * cell
		b.foot = (FOOT - 0.5) * cell
		b.lean = Vector2.ZERO if float(g[2]) > 0.0 else _way * (float(g[1]) - d.baked * (1.0 - int(g[0]) % 4))
		b.queue_redraw()
		var ground := at + Vector2(0.0, d.who.sprite_offset.y * k / d.who.sprite_scale + b.foot * k)
		_shade.quad(ground, Vector2(62.0, 24.0) * k * (1.0 - 0.3 * float(g[2])), 0.0, Color(d.shadow_color, d.shadow_color.a * (1.0 - 0.5 * float(g[2]))))
		if b.get_meta(&"leg", -1) != g[3]:  # 새 발을 디뎠다
			b.set_meta(&"leg", g[3])
			_puffs.append(Vector4(ground.x, ground.y, _u, k * VfxRng.range_f(0.8, 1.15)))
			if _puffs.size() > PUFFS:
				_puffs.pop_front()
	if not left and _u > 0.0 and (_puffs.is_empty() or _u - _puffs[-1].z > d.dust_time):
		_end()


func _draw() -> void:
	_dust.open()
	for p in _puffs:
		var q := (_u - p.z) / d.dust_time
		if q < 1.0:
			var r := Vector2(d.dust_size * (0.8 + 0.6 * q), d.dust_size * (0.45 + 0.2 * q)) * p.w  # 그림의 머리가 발, 꼬리가 달려온 쪽
			_dust.quad(Vector2(p.x, p.y - r.y * 0.25) - _way * r.x * (0.3 + 0.2 * q), r, (-_way).angle(), Color(d.dust_color, d.dust_color.a * (1.0 - q * q)))
	_shade.flush(self, d.shadow)
	_dust.flush(self, d.dust)
