class_name VenomGrass
extends SlipField
## 독풀 (BossDebuffData GRASS, 죽림공 광폭 "독풀 돋우기" 27): 낫을 박은 자리에서 낮고 뾰족한 풀 포기가 번져 설 자리가 준다.
## 싹(sprout초, 안 다침) → 다 자란 풀 (밟고 서 있으면 hurt_every초마다 조금씩 닳음). 영웅의 평타·기술이 닿은 포기는 베여 사라진다.
## 내닫는 동안은 안 다친다. 대장에게 가는 길 하나는 늘 비어 있다. 사는 동안·필살이 시작되면 걷힘은 SlipField와 같은 길.
## 봇·시험이 읽는 곳: covers(자리) = 지금 다치는 자리 · nearest_safe(자리) · standing() = 남은 포기 수.
## 그림: 포기 전부가 그물 하나·그리기 한 번, 꼭짓점은 처음 한 번 (자라고 흔들리고 베이는 것은 venom_grass.gdshader).

const SHADER := preload("res://shaders/venom_grass.gdshader")
const MAX := 64  ## 셰이더 칸 수 (venom_grass.gdshader tuft[64])

var reach := 300.0
## 포기: x·y = 이 노드에서의 자리, z = 돋기 시작하는 때, w = 베인 때 (-1 = 서 있음).
var tufts: Array[Vector4] = []
var cuts := 0
var _wait := 0.0
var _mesh_on := false


func settle(area: PackedVector2Array) -> void:
	reach = data.spread_width * 0.5
	var toward := boss.global_position - global_position if is_instance_valid(boss) else -dir
	var way := toward.normalized() if toward.length() > 1.0 else Vector2.UP
	var lanes := maxi(int(BossDebuffData.at(data.lanes, boss.difficulty_mode if is_instance_valid(boss) else 0)), 1)
	var row := 0
	var y := -reach
	while y <= reach:
		var x := -reach + (data.grass_gap * 0.5 if row % 2 == 1 else 0.0)
		while x <= reach:
			var p := Vector2(x + 19.0 * sin(x * 12.9 + y * 4.1), y + 17.0 * sin(x * 7.3 + y * 11.7))  # 줄 맞춰 심은 듯 보이지 않게
			if tufts.size() < MAX and p.length() <= reach - data.grass_foot * 0.5 and not _in_lane(p, way, lanes, data.lane_half) and (area.size() < 3 or WalkArea.contains(area, global_position + p)):
				tufts.append(Vector4(p.x, p.y, maxf(p.length() - length, 0.0) / data.spread_speed, -1.0))
			x += data.grass_gap
		y += data.grass_gap * 0.87
		row += 1
	_listen()
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	material = data.palette.material(SHADER)
	(material as ShaderMaterial).set_shader_parameter("sprout", data.sprout)
	_send()
	_mesh_on = true
	var up := IceSpikes.burst(get_parent(), global_position, length * 0.9)
	if up:
		up.paint(data.palette)


## 길: 첫째는 대장 쪽, 나머지는 고르게 돌아가며.
static func _in_lane(p: Vector2, way: Vector2, lanes: int, half: float) -> bool:
	for i in lanes:
		var u := way.rotated(TAU * i / lanes + (0.35 if i > 0 else 0.0))
		if p.distance_to(u * maxf(p.dot(u), 0.0)) < half:
			return true
	return false


## 영웅의 평타·기술 신호를 듣는다. 이름 있는 함수로 잇고 사라질 때 끊는다 (_exit_tree).
func _listen() -> void:
	if not is_instance_valid(player):
		return
	var aa := player.get_node_or_null(^"AutoAttack") as AutoAttack
	if aa:
		aa.melee_swung.connect(_on_swung)
		aa.ranged_windup.connect(mow)
	var c := player.get_node_or_null(^"SkillCaster") as SkillCaster
	if c:
		c.skill_cast.connect(_on_cast)


func _exit_tree() -> void:
	if not is_instance_valid(player):
		return
	var aa := player.get_node_or_null(^"AutoAttack") as AutoAttack
	if aa:
		if aa.melee_swung.is_connected(_on_swung):
			aa.melee_swung.disconnect(_on_swung)
		if aa.ranged_windup.is_connected(mow):
			aa.ranged_windup.disconnect(mow)
	var c := player.get_node_or_null(^"SkillCaster") as SkillCaster
	if c and c.skill_cast.is_connected(_on_cast):
		c.skill_cast.disconnect(_on_cast)


func _on_swung(way: Vector2, _hits: int) -> void:
	mow(way)


func _on_cast(_slot: SkillCaster.Slot, _hits: int) -> void:
	mow(Vector2.ZERO)


## 영웅이 벤다: way = 휘두른 쪽 (0이면 둘레 전부 = 기술). 베인 수.
func mow(way: Vector2) -> int:
	if not is_instance_valid(player):
		return 0
	var from := player.global_position - global_position
	var n := 0
	for i in tufts.size():
		var f := tufts[i]
		var off := Vector2(f.x, f.y) - from
		var far := off.length()
		var hit := far <= data.mow_skill if way == Vector2.ZERO else far <= data.mow_around or (far <= data.mow_px and absf(way.angle_to(off)) <= deg_to_rad(data.mow_half_deg))
		if f.w < 0.0 and _t >= f.z and hit:
			tufts[i].w = _t + far * 0.0004  # 가까운 것부터 차례로
			n += 1
	if n > 0:
		cuts += n
		_send()
		if Feedback.instance:
			Feedback.instance.play(&"mat_blade", 0.0, 1.35)
	return n


func ripe(f: Vector4) -> bool:
	return f.w < 0.0 and _t >= f.z + data.sprout


func standing() -> int:
	return tufts.filter(func(f: Vector4) -> bool: return f.w < 0.0).size()


## 지금 서 있으면 다치는 자리.
func covers(at: Vector2) -> bool:
	if left <= DRY * 0.5:
		return false
	var p := at - global_position
	return tufts.any(func(f: Vector4) -> bool: return ripe(f) and p.distance_to(Vector2(f.x, f.y)) <= data.grass_foot)


## 가장 가까운 안 다칠 자리 (16방향, 20px씩).
func nearest_safe(from: Vector2) -> Vector2:
	for r in range(0, int(reach * 2.0), 20):
		for i in 16:
			var p := from + Vector2.from_angle(TAU * i / 16.0) * r
			if not tufts.any(func(f: Vector4) -> bool: return f.w < 0.0 and (p - global_position).distance_to(Vector2(f.x, f.y)) <= data.grass_foot + 6.0):
				return p
	return from


func holds() -> bool:
	return is_instance_valid(player) and covers(player.global_position)


func _touch(delta: float) -> void:
	if not is_instance_valid(boss):  # 지워진 대장은 넘기지 않는다 (바닥은 곧 마름)
		return
	_wait = maxf(_wait - delta, 0.0)
	if not _told and _t > 0.2:
		_told = true
		BossDebuff.say(boss, data, 1.4)
	if _wait > 0.0 or player.is_invulnerable() or not covers(player.global_position):
		return
	_wait = data.hurt_every
	player.hit_log.note(&"poison")
	PlayerHurt.light(player, maxi(roundi(player.health.max * BossDebuffData.at(data.hurt_frac, boss.difficulty_mode)), 1), &"poison")


func _send() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	var all := PackedVector4Array(tufts)
	all.resize(MAX)
	m.set_shader_parameter("tuft", all)


func _look() -> void:
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


## 그물 한 번: 색 칸에 (포기 번호, 높이, 가로 자리, 몫: 0 바닥 얼룩 · 0.5 밑동 · 1 윗동), UV에 뿌리 자리.
func _draw() -> void:
	if not _mesh_on:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for n in tufts.size():
		var c := Vector2(tufts[n].x, tufts[n].y)
		var id := n / 255.0
		var k := pts.size()
		pts.append(c)
		uvs.append(c)
		cols.append(Color(id, 0.0, 0.0, 0.0))
		for i in 12:
			var a := TAU * i / 12.0
			pts.append(c + Vector2(cos(a), sin(a) * 0.62) * data.grass_foot * (1.2 + 0.18 * sin(i * 2.6 + n)))
			uvs.append(c)
			cols.append(Color(id, 0.0, 1.0, 0.0))
			idx.append_array([k, k + 1 + i, k + 1 + (i + 1) % 12])
	for n in tufts.size():
		var c := Vector2(tufts[n].x, tufts[n].y)
		var big := 0.85 + 0.35 * VfxRng.f()
		for i in 10:  # 뒷잎 여섯 · 앞잎 넷: 두툼한 칼잎이 사방으로 벌어진 포기 (마당의 가는 풀과 갈리게)
			var front := i >= 6
			var u := (i - 6 + 0.5) / 4.0 * 2.0 - 1.0 if front else (i + 0.5) / 6.0 * 2.0 - 1.0
			var root := c + Vector2(u * 13.0, 7.0 if front else -3.0)
			var tall := (lerpf(40.0, 22.0, absf(u)) if front else lerpf(84.0, 44.0, absf(u))) * big * (0.9 + 0.2 * VfxRng.f())
			var lean := u * (58.0 if front else 52.0) * big + 12.0 * (VfxRng.f() - 0.5)
			_blade(pts, uvs, cols, idx, root, tall, lean, n / 255.0)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), InkNoise.texture().get_rid())


static func _blade(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, root: Vector2, tall: float, lean: float, id: float) -> void:
	for part: Array in [[0.5, 0.0, 0.35], [1.0, 0.35, 0.55, 0.78, 1.0]]:
		for i in range(1, part.size()):
			var h: float = part[i]
			var mid := root + Vector2(lean * h, -tall * h * (1.25 - 0.25 * h))
			var w := 9.0 * (1.0 - h) * (1.0 + 0.9 * h)
			var k := pts.size()
			for s: float in [-1.0, 1.0]:
				pts.append(mid + Vector2(w * s, 0.0))
				uvs.append(root)
				cols.append(Color(id, h, 0.5 + 0.5 * s, float(part[0])))
			if i > 1:
				idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
