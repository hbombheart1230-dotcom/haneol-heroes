class_name VenomGrass
extends SlipField
## 독풀 (BossDebuffData GRASS, 죽림공 광폭 "독풀 돋우기" 27): 낫을 박은 자리에서 낮고 뾰족한 풀 포기가 번져 설 자리가 준다.
## 싹(sprout초, 안 다침) → 다 자란 풀 (밟고 서 있으면 hurt_every초마다 조금씩 닳음). 영웅의 평타·기술이 닿은 포기는 베여 사라진다.
## 내닫는 동안은 안 다친다. 대장에게 가는 길 하나는 늘 비어 있다. 사는 동안·필살이 시작되면 걷힘은 SlipField와 같은 길.
## 봇·시험이 읽는 곳: covers(자리) = 지금 다치는 자리 · nearest_safe(자리) · standing() = 남은 포기 수.
## 그림은 VenomTuftArt (바닥 한 번 + 잎 한 번, 33): 놓을 때 한 번 만들고 자라고 흔들리고 베이는 것은 venom_grass.gdshader.

const SHADER := VenomTuftArt.SHADER
const HUSH := 0.15  ## 예고에 가라앉고 되돌아오는 초
const MAX := 64  ## 셰이더 칸 수 (venom_grass.gdshader tuft[64])

var reach := 300.0
## 포기: x·y = 이 노드에서의 자리, z = 돋기 시작하는 때, w = 베인 때 (-1 = 서 있음).
var tufts: Array[Vector4] = []
var cuts := 0
var _wait := 0.0
var _hush := 0.0
var _mats: Array[ShaderMaterial] = []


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
	for i in 2:
		_mats.append(data.palette.material(SHADER))
		_mats[i].set_shader_parameter("sprout", data.sprout)
	material = _mats[0]
	add_child(VenomTuftArt.blades(tufts, _mats[1], reach))
	_send()
	queue_redraw()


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
	var all := PackedVector4Array(tufts)
	all.resize(MAX)
	for m in _mats:
		m.set_shader_parameter("tuft", all)


## 대장이 예고하는 동안 풀이 가라앉는 몫 (0~1): 예고 테는 풀 위에 그려지지만 밝은 잎 사이에서 묻힌다.
func hushed(was: float, delta: float) -> float:
	var told := is_instance_valid(boss) and boss.attack != null and boss.attack.state == EnemyAttack.State.WINDUP
	return move_toward(was, 1.0 if told else 0.0, delta / HUSH)


func _look() -> void:
	_hush = hushed(_hush, get_physics_process_delta_time())
	for m in _mats:
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("hush", _hush)
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


func _draw() -> void:
	if not _mats.is_empty():
		VenomTuftArt.ground(self, tufts, data.grass_foot, length)
