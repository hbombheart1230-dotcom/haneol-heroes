class_name AmbushCovers
extends RefCounted
## 4군 매복의 숨는 곳 그리기 (35, AmbushCoverData): 화면 양옆에 놓이고, 적이 선 높이는 비켜 선다 (덮지 않게).
## 처음 자리의 땅에 박혀 있고(화면이 움직여도 안 미끄러짐), 화면 안쪽으로 들어오게 되면 옅어진다. 밑동마다 흙 그늘을 깔아 바닥에 붙인다. 그늘 한 번 + 그림마다 한 번.

const RISE := 0.42  ## 다 자라거나 다 밀고 들어오는 데 (초)
const ROOM := Vector2(150, 120)  ## 하나가 화면 끝에서 차지하는 폭·높이 (px)

var d: AmbushSceneData
var _look: AmbushCoverData
var _slots: Array[Vector3] = []  ## (쪽 ±1, 높이 px, 저마다 0~1)
var _batches: Array[SetPieceBatch] = []


func _init(data: AmbushSceneData) -> void:
	d = data


## 이 구역의 숨는 곳. 구역이 더 많으면 마지막 것.
static func pick(data: AmbushSceneData, zone: int) -> AmbushCoverData:
	return data.covers[clampi(zone, 0, data.covers.size() - 1)] if not data.covers.is_empty() else null


## 한쪽에 cover_count개, 고른 높이에서 시작해 제 쪽 가장자리 적과 cover_clear 넘게 떨어진 가까운 높이로 옮긴다. 자리가 없으면 안 놓는다.
## props = 바닥에 선 그림들의 네모 (화면 왼쪽 위 기준, floor_boxes): 그 위에 겹쳐 놓지 않는다.
static func place(data: AmbushSceneData, size: Vector2, foes: Array[Vector2], props: Array[Rect2] = []) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g in 2:
		var side := 1.0 if g == 0 else -1.0
		var near := foes.filter(func(p: Vector2) -> bool: return (p.x if g == 0 else size.x - p.x) < 170.0)
		var taken: Array[float] = []
		for k in data.cover_count:
			var own := fposmod((k * 2 + g) * 0.618034, 1.0)
			var want := lerpf(data.lane.x, data.lane.y, (k + 0.5 + (own - 0.5) * 0.4) / data.cover_count) * size.y
			for step in 9:
				var y := want + (22.0 * ((step + 1) / 2)) * (1.0 if step % 2 == 0 else -1.0)
				if near.any(func(p: Vector2) -> bool: return absf(p.y - y) < data.cover_clear) or taken.any(func(t: float) -> bool: return absf(t - y) < 110.0):
					continue
				var box := Rect2(0.0 if g == 0 else size.x - ROOM.x, y - ROOM.y, ROOM.x, ROOM.y + 8.0)
				if props.any(func(r: Rect2) -> bool: return r.intersects(box)):
					continue
				taken.append(y)
				out.append(Vector3(side, y, own))
				break
	return out


## 바닥에 선 그림들의 네모: 보이는 흩뿌림 소품, 구역 표지(깃대), 엄폐 바위. o = 화면 왼쪽 위.
static func floor_boxes(host: StageHazards, o: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var arena := host.get_parent() as Arena if host else null
	if arena == null:
		return out
	if arena.props and arena.props.visible:  # 구역에 따라 숨긴다 (ZoneLook)
		for it in arena.props.items:
			if it[1] == 2:
				out.append(StageProps.picture_rect(it[0], arena.props.theme.prop_textures[it[3]].get_size() * it[2]))
	if arena.landmarks:
		for l in arena.landmarks.items:
			if l and l.texture:
				out.append(l.rect())
	for c in host.get_children():
		if c is StoneCover:
			var cd: CoverData = c.data
			for p in cd.pieces:
				var tex := cd.intact[int(p.z)]
				var tall := cd.heights[int(p.z)]
				out.append(StageProps.picture_rect(Vector2(p.x, p.y), Vector2(tall * tex.get_width() / tex.get_height(), tall)))
	for i in out.size():
		out[i] = Rect2(out[i].position - o, out[i].size).grow(-out[i].size.x * 0.1)  # 그림 가장자리는 비어 있다
	return out


func begin(zone: int, size: Vector2, foes: Array[Vector2], props: Array[Rect2] = []) -> void:
	_look = pick(d, zone)
	_slots = place(d, size, foes, props)
	_slots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	_batches.clear()
	for p in _look.pics if _look else []:
		_batches.append(SetPieceBatch.new())


func clear() -> void:
	_slots.clear()
	_batches.clear()


## shade = 흙 그늘을 모을 묶음 (군사 그림자와 같은 그림이라 같이 그린다), o = 처음 화면 왼쪽 위 (땅), now = 지금 화면 왼쪽 위.
func paint(shade: SetPieceBatch, u: float, burst: float, o: Vector2, now: Vector2, size: Vector2, thin: float) -> void:
	if _look == null or _batches.is_empty():
		return
	for b in _batches:
		b.open()
	var t := u - (burst - d.cover_lead)
	for k in _slots.size():
		var side := _slots[k].x
		var own := _slots[k].z
		var up := smoothstep(0.0, 1.0, (t - own * 0.16) / RISE) * smoothstep(0.0, 1.0, (d.after - u - own * 0.08) / 0.4)
		if up <= 0.0:
			continue
		var n := k % _batches.size()
		var pic := _look.pics[n]
		var tall: float = _look.tall[n] * (0.92 + 0.16 * own)
		var sz := Vector2(tall * pic.get_width() / pic.get_height(), tall)
		var away := 0.0 if _look.grows else (1.0 - up) * (sz.x + _look.inset)
		var foot := o + Vector2(size.x * 0.5 - side * (size.x * 0.5 - _look.inset + 26.0 * own + away), _slots[k].y)
		var ang := _tilt(t, u - burst - own * d.burst_wait, k, side, up)
		var grow := up if _look.grows else 1.0
		var a := (minf(up * 1.6, 1.0) if _look.grows else 1.0) * thin * edge_fade(foot.x - now.x, side, size.x)
		if a <= 0.0:
			continue
		if not _look.own_shadow.has(n):
			shade.quad(foot + Vector2(0, 1), Vector2(sz.x * 0.8, maxf(tall * 0.24, 22.0)), 0.0, Color(d.ground_color, d.ground_color.a * a))
			shade.quad(foot + Vector2(sz.x * 0.06, 0), Vector2(sz.x * 0.66, maxf(tall * 0.13, 12.0)), 0.0, Color(d.ground_color, d.ground_color.a * a))
		var c := foot + Vector2(0, _look.sink[n] * tall) + Vector2(0, -sz.y * grow * 0.5).rotated(ang)
		_batches[n].quad(c, sz * Vector2(1.0, grow), ang, Color(_look.tint, _look.tint.a * a), _look.mirror and own > 0.5)


## 화면이 움직여 안쪽으로 들어온 만큼 옅어진다 (싸움터 한가운데 서 있지 않게). x = 지금 화면 왼쪽 끝에서의 거리.
static func edge_fade(x: float, side: float, width: float) -> float:
	return 1.0 - smoothstep(100.0, 210.0, x if side > 0.0 else width - x)


## 위에 덮는 그림 (군사 앞): paint가 모은 것.
func flush(ci: CanvasItem) -> void:
	for n in _batches.size():
		_batches[n].flush(ci, _look.pics[n])


## 먼저 부스럭 흔들리다 딱 멈추고, 군사가 뛰쳐나가면 그쪽으로 젖혀졌다 되돌아온다.
func _tilt(t: float, out: float, k: int, side: float, up: float) -> float:
	var hush := clampf(1.0 - (t - d.cover_lead * 0.62) / 0.08, 0.0, 1.0)
	var ang := sin(t * 38.0 + k * 1.9) * _look.sway * hush * up
	if out > 0.0:
		ang += side * _look.kick * exp(-out * 5.0) * cos(out * 17.0)
	return ang
