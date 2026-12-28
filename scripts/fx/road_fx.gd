class_name RoadFx
extends Node2D
## 길을 따라 나는 효과 (30, RoadFxData): 네모 하나와 조각을 그물 하나로 한 번 만들고 셰이더가 나이로 움직인다. 그리기 한 번.
## x = 길 (0 = 친 적), 폭 = 맞는 띠 폭. 적과 영웅 아래. 난수는 VfxRng. 판정·시간은 읽기만.

const START := 0.03  # 맞는 칸에 이미 달리기 시작
const SHARD_MAX := 28
const FOOT := 0.13  # 솟는 조각의 밑동이 뾰족해지는 몫 (조각 높이 대비)
const FLAKE := 1000.0  # 눈송이 꼭짓점의 표시 (UV.x = -(이 값 + 귀)): 네모의 px 자리와 절대 안 겹치게 멀리 (road_pull.gdshader와 같은 값)
const WINDS := 4  # 당김의 바람결 줄기 (보통)
const HAND := Vector2(120, 130)  # 손이 길 가운데 줄에서 벗어나는 한도 px (길 쪽, 옆). 당김의 네모는 이만큼 넓다

var data: RoadFxData
var length := 0.0
var width := 0.0
var hook := Vector2.ZERO  # 당김: x = 걸린 자리 (길 위 px, 헛치면 길 끝), y = 끄는 거리 px (헛치면 길이만큼 되감김)
var caught := false
var bold := 1.0  # 당김: 줄·갈고리·바람결 굵기 배율
var winds := WINDS
var owner_ref: WeakRef  # 당김: 줄을 쥔 대장 (손을 따라간다)
var _t := START


## 치는 순간 (BossElementFx.burst): 제 원소에 이 종류의 길이 걸려 있으면 그것만 그리고 true (빌려 쓰는 정예·중장은 예전대로).
static func strike(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet) -> bool:
	var r := of(fx, d)
	var f := Feedback.instance
	if r == null or e.attack == null or f == null or f.fx == null:
		return false
	var from := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	var aim := e.attack.aim_dir.normalized()
	var to := from + aim * d.length
	var tier := FxWeightData.tier_of(e, d)
	var w := FxWeightData.data()
	if r.kind != RoadFxData.Kind.PULL:  # 등급: 띠 폭(판정 밖 over_max까지)·조각, 4단계는 옆에 금 한 줄 더
		r = w.thick(r, tier, ["shard_px"])
		if w.again(tier) > 0:
			var side := aim.orthogonal() * d.width * w.SIDE_AGAIN
			play(r, from + side, to + side, d.width * w.THICK_AGAIN)
		return play(r, from, to, d.width * w.art_k(tier)) != null
	var g := grab(e, d, from, aim)
	var n := play(r, from, to, d.width * w.art_k(tier), g, e.attack.last_hit)
	if n:
		n.owner_ref = weakref(e)
		n.heavier(tier)
		n._show()
	return n != null


## 당김의 등급 (37): 그림 폭은 이미 판정 끝이라, 보통(3단계)보다 높으면 줄·갈고리·바람결이 굵어지고 바람결이 한 줄기 더.
func heavier(tier: int) -> void:
	var w := FxWeightData.data()
	bold = maxf(w.width(tier) / w.width(BossFxFrame.BASE_TIER), 1.0)
	winds = WINDS + w.again(tier)
	(material as ShaderMaterial).set_shader_parameter("bold", bold)
	(material as ShaderMaterial).set_shader_parameter("winds", winds)


## 당김의 (걸린 자리, 끄는 거리) px. 판정은 이미 났다 (EnemyAttackPhase.land의 last_hit) — 막음·무적으로 빗나갔으면 갈고리는 길 끝까지 갔다 되감긴다.
## 버팀(CcGuard) 중이면 걸리되 안 끌리고, 버티는 힘(cc_taken_scale)만큼 덜 끌린다 (EnemyActions.control과 같은 셈).
static func grab(e: Enemy, d: EnemyAttackData, from: Vector2, aim: Vector2) -> Vector2:
	var p: Player = MetaRef.valid(e.target) as Player
	if p == null or not e.attack.last_hit:
		return Vector2(d.length, d.length)
	var at := clampf((p.global_position - from).dot(aim), 0.0, d.length)
	var room := maxf(e.global_position.distance_to(p.global_position) - e.body_radius - p.body_radius, 0.0)
	return Vector2(at, 0.0 if p.cc_guard.blocks(e) else minf(d.pull_distance, room) * p.cc_taken_scale())


static func of(fx: EnemyFxSet, d: EnemyAttackData) -> RoadFxData:
	if fx == null or fx.element == null or d == null or d.length <= 1.0:
		return null
	return fx.element.roads.get(int(d.kind)) as RoadFxData


static func play(r: RoadFxData, from: Vector2, to: Vector2, band_w: float, grab: Vector2 = Vector2.ZERO, held: bool = false) -> RoadFx:
	var f := Feedback.instance
	if r == null or r.palette == null or f == null or f.fx == null or not f.fx.is_inside_tree() or from.distance_to(to) <= 1.0 or band_w <= 1.0:
		return null
	var host: Node = f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null
	if host == null:
		host = f.fx
	var n := make(r, from.distance_to(to), band_w, (to - from).angle(), grab, held)
	host.add_child(n)
	n.global_transform = Transform2D((to - from).angle(), from)
	if r.kind == RoadFxData.Kind.CRACK:
		host.move_child(n, 0)  # 언 땅은 맨 아래: 예고·덫·솟는 기둥을 덮지 않는다 (독립 검토 12-25)
	else:
		BossHitFx.below_bodies(host, n)
	return n


## 둥근 판 (RoadFxData.disc): 가운데 at, 맞는 거리 reach (판의 반지름 = reach × cover).
static func burst(r: RoadFxData, at: Vector2, reach: float) -> RoadFx:
	if r == null:
		return null
	var radius := reach * r.cover
	return play(r, at - Vector2(radius, 0), at + Vector2(radius, 0), radius * 2.0)


## 발밑의 작은 판: 달리는 쪽(way)으로 길쭉하고(넓이는 그대로) 판마다 조각 수·돌림이 다르다 (이만주 사냥개 33).
const STRETCH := 1.28


static func paw(r: RoadFxData, at: Vector2, reach: float, way: Vector2) -> RoadFx:
	var n := burst(r, at, reach)
	if n == null:
		return null
	var turn := way.angle() + VfxRng.range_f(-0.25, 0.25)
	var grow := Vector2(STRETCH, 1.0 / STRETCH) * VfxRng.range_f(0.94, 1.06)
	n.global_transform = Transform2D(turn, grow, 0.0, at - Vector2.from_angle(turn) * n.length * 0.5 * grow.x)
	(n.material as ShaderMaterial).set_shader_parameter("rays", float(VfxRng.range_i(4, 7)))
	return n


static func make(r: RoadFxData, long: float, band_w: float, turn: float, grab: Vector2 = Vector2.ZERO, held: bool = false) -> RoadFx:
	var n := RoadFx.new()
	n.data = r
	n.length = long
	n.width = band_w
	n.hook = grab
	n.caught = held
	var m := ShaderMaterial.new()
	m.shader = r.shader()
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("size_px", Vector2(long, band_w))
	m.set_shader_parameter("run", r.run)
	m.set_shader_parameter("life", r.life)
	m.set_shader_parameter("seed", VfxRng.f())
	m.set_shader_parameter("up", Vector2.UP.rotated(-turn))  # 화면 위쪽 (조각이 서는 쪽)
	for k: String in ["hot", "core", "body", "deep", "ink"]:
		m.set_shader_parameter(k, r.palette.get(k))
	if r.kind == RoadFxData.Kind.CRACK:
		m.set_shader_parameter("disc", 1.0 if r.disc else 0.0)
		m.set_shader_parameter("snap", r.snap)
		m.set_shader_parameter("solid", r.solid)
	if r.kind == RoadFxData.Kind.PULL:
		m.set_shader_parameter("hook_x", grab.x)
		m.set_shader_parameter("drag_px", grab.y)
		m.set_shader_parameter("caught", 1.0 if held else 0.0)
		m.set_shader_parameter("rope", r.rope)
		m.set_shader_parameter("iron", r.iron)
	n.material = m
	n._show()
	return n


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life:
		queue_free()
		return
	_show()


func _show() -> void:
	(material as ShaderMaterial).set_shader_parameter("age", _t)
	var e := owner_ref.get_ref() as Enemy if owner_ref else null
	var at := EnemyBladeTrail.hand(e) if e and is_inside_tree() else Vector2.INF
	if at.is_finite():
		(material as ShaderMaterial).set_shader_parameter("hand", hold(to_local(at)))


## 손 자리를 네모 안으로 (순수).
static func hold(at: Vector2) -> Vector2:
	return at.clamp(-Vector2(HAND.x * 0.5, HAND.y), HAND)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var h := width * 0.5
	for c in quad():
		pts.append(c)
		uvs.append(c)  # 셰이더는 px 자리로 읽는다 (폭 가운데 = 0)
		cols.append(Color.WHITE)
	idx.append_array([0, 1, 2, 0, 2, 3])
	for s in shards():
		_shard(s, pts, uvs, cols, idx)
	for i in data.flakes:
		var at := Vector2(lerpf(0.3, 1.0, VfxRng.f()) * length, VfxRng.range_f(-h, h))
		var c := Color(VfxRng.f(), VfxRng.f(), VfxRng.f(), VfxRng.f())
		var n := pts.size()
		for j in 4:
			pts.append(at)
			uvs.append(Vector2(-FLAKE - j, 0))
			cols.append(c)
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


## 길의 네모 (px, 셰이더가 읽는 자리 그대로). 당김은 손이 움직일 만큼 넓다.
func quad() -> PackedVector2Array:
	var pull := data.kind == RoadFxData.Kind.PULL
	var side := maxf(width * 0.5, HAND.y + 16.0) if pull else width * 0.5
	var back := -HAND.x * 0.5 - 8.0 if pull else 0.0
	return [Vector2(back, -side), Vector2(length, -side), Vector2(length, side), Vector2(back, side)]


## 조각 자리 (띠 안쪽 양 가장자리를 번갈아): [{at, h, lean}]. 앞에서 뒤로 차례.
func shards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if data.shard_gap <= 0.0:
		return out
	var n := mini(int(length / data.shard_gap), SHARD_MAX)
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := length * (i + 0.5 + VfxRng.range_f(-0.3, 0.3)) / n
		var tall := lerpf(data.shard_px.x, data.shard_px.y, VfxRng.f())
		var at := Vector2(x, side * width * VfxRng.range_f(0.3, 0.42))
		if data.disc:  # 둥근 판: 둘레를 돌아가며
			at = Vector2(length * 0.5, 0) + Vector2.from_angle(TAU * (i + VfxRng.range_f(-0.3, 0.3)) / n) * width * (VfxRng.range_f(0.16, 0.27) if data.snap > 0.0 else VfxRng.range_f(0.24, 0.42))  # 파인 골(0.56) 안쪽에
		out.append({"at": at, "h": tall, "lean": Vector2(0.25, side * 0.3) * tall * VfxRng.range_f(0.5, 1.0)})
	return out


## 이 자리가 깨지는 때 (run의 몫): 길은 앞에서 뒤로, 넓은 띠는 가운데에서 바깥으로 (road_crack.gdshader의 spread와 같은 갈림).
func born(at: Vector2) -> float:
	if width > 150.0 and width > length * 0.5:
		return clampf(maxf(absf(at.x / length - 0.5), absf(at.y) / width) * 2.0, 0.0, 1.0) * 0.9
	return at.x / length


## 조각 하나 = 면 셋 (먹 테·그늘·빛), 면마다 솟는 세모 + 땅에 박힌 밑동 세모 (12-26: 밑동이 곧은 변이라 잘린 그림으로 보였다). UV = (-(10 + 면), 솟는 때의 몫), COLOR = (부서져 나는 쪽, 밝기, 날아가는 힘, 높이 ÷ 100).
func _shard(s: Dictionary, pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var at: Vector2 = s["at"]
	var tall: float = s["h"]
	var tip: Vector2 = at + (s["lean"] as Vector2)
	var up := (material as ShaderMaterial).get_shader_parameter("up") as Vector2
	var across := up.orthogonal() * tall * 0.2
	var foot := at + across * 0.1 - up * tall * FOOT  # 등줄(빛·그늘 면이 만나는 곳) 아래
	var when := born(at)
	for face in 3:
		var a := at - across * (1.25 if face == 0 else (1.0 if face == 1 else 0.1))
		var b := at + across * (1.25 if face == 0 else (0.1 if face == 1 else 1.0))
		var c := Color(VfxRng.f(), VfxRng.f(), VfxRng.f(), 0.0)
		var n := pts.size()
		pts.append_array([a, b, tip, foot - up * tall * 0.03 if face == 0 else foot])
		for j in 4:
			uvs.append(Vector2(-10.0 - face, when))
			c.a = tall * (1.08 if face == 0 else 1.0) / 100.0 if j == 2 else 0.0
			cols.append(c)
		idx.append_array([n, n + 1, n + 2, n, n + 3, n + 1])
