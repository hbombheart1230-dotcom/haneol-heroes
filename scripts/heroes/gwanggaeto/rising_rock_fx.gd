class_name RisingRockFx
extends Node2D
## 뇌진격 몰아치기 '솟는 바위'의 그림 (32): 바깥에서 가장 센 적의 발밑으로 달려드는 금 + 그 금에서 쐐기 바위들이 부챗살로 치솟아 적을 받쳐 올렸다 떨어진다.
## 바위는 RisingRockMesh의 그물에 제 셰이더 (RisingRockSlab, 결은 뇌진격 구덩이의 먹결), 금은 뇌진격의 금. 새 그림 없음 (따로 그린 바위산은 뺐다, 메인 12-26).
## 그리기 둘 (금 띠 한 묶음, 바위 그물 하나)과 흙먼지. 모두 몸 아래 층이라 몸을 덮지 않는다.
## 시간은 게임 시간이라 멈칫에 같이 선다. 그림뿐, 판정·피해는 RisingRockRun.

const UP := 0.06    ## 판이 다 솟는 시간 (초)
const STAND := 0.25  ## 솟은 채 서 있는 시간 (0.12초는 완성 옆에서 안 보였다, 메인 12-27)
const DROP := 0.08  ## 떨어져 꽂히는 시간
const GONE := 0.09   ## 꽂힌 판과 금이 걷히는 시간: 솟음부터 다 해서 0.48초
const SHIFT := 1600.0  ## 다시 고른 자리로 금이 옮겨 가는 빠르기 (px/초)
const MIN_CRACKS := 5
const JOINTS := 7
const CRACK_W := 46.0
const GAPE := 1.5  ## 솟는 순간 금의 밑동이 이만큼 더 벌어진다 (몫): 판이 그 틈에서 솟아 금과 한 덩이로 읽힌다
const LEAST := 92.0
const BIG := 1.4     ## 바위 그물을 통째로 키우는 배율: 밑동은 맞는 자리 안 그대로, 키가 자란다 (메인 12-28)
const PUSH := 28.0  ## 솟는 바위가 맞은 적의 몸을 받쳐 올리는 높이 (px, 그림만: 자리와 판정은 땅 그대로)
const THIN := 0.3   ## 바위 앞의 흙먼지는 이만큼만 남는다 (졸병은 바위가 먼지에 묻혔다, 메인 12-27)
const RAISED := &"rock_raised"
const FEET := 0.7  ## 발 딛는 줄 = 몸 반지름의 이만큼 아래 (EnemyArt의 그림자와 같은 자리)

var foe: Enemy
var hero := Vector2.ZERO  # 기술을 낸 자리
var spot := Vector2.ZERO  # 솟을 자리: 고른 순간의 발밑 (뛰어 나가면 빗나간다)
var gather := 0.35  ## 금이 다 모여드는 시간
var tall := 90.0
var tone := Color.WHITE  # 짝패 무너지는 땅: 금의 흰 테가 그 땅의 흙빛으로 (GwSlabRide)
var side := 1.0  ## 큰 판이 서는 쪽: 영웅이 왼쪽이면 오른쪽 (1), 오른쪽이면 왼쪽 (-1)
var feet := Vector2.ZERO  # 적의 자리에서 발까지
var hold := INF  ## 땅에 선 바위의 끝 = 맞는 자리의 끝 (px)
var data: EarthCrackData
var ground: Node  # 무대 바닥을 찾는 자리 (FxLayer)
var _paths: Array[PackedVector2Array] = []  # 바깥 끝 → 발밑 (노드 = 발밑이 원점)
var _t := 0.0
var _stopped := false
var _slabs: RisingRockSlab
var _carries := false  # 지금 이 바위가 적을 받치고 있다


## tips = 첫 내리찍기 금의 끝들 (세계 좌표): 거기서 이어 돌아온다.
static func spawn(ctx: SkillContext, d: EarthCrackData, p_foe: Enemy, center: Vector2, reach: float, tips: PackedVector2Array, time: float) -> RisingRockFx:
	if d == null or d.crack_tex == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := RisingRockFx.new()
	fx.data = d
	fx.ground = ctx.fx
	fx.gather = maxf(time, 0.01)
	fx.hero = center
	fx.aim(p_foe)
	var at := fx.spot + fx.feet
	fx._paths = plan(at, center, reach, tips, VfxRng.i())
	ctx.add_to_world(fx, at)
	GwSlabRide.meet(fx)
	return fx


## 맞을 적 (고른 적이 먼저 쓰러지면 다시): 바위 크기도 그 적에게 맞추고, 금은 SHIFT 빠르기로 옮겨 간다.
func aim(p_foe: Enemy) -> void:
	if foe != p_foe:
		_push(0.0)
	foe = p_foe
	spot = p_foe.global_position
	feet = Vector2(0.0, p_foe.body_radius * FEET)
	tall = clampf(-GuardIcon.head_top(p_foe, GuardIconData.get_default()), LEAST, RisingRockMesh.MOST)
	hold = RisingRockRun.HIT + SkillContext.edge_of(p_foe)
	side = -1.0 if spot.x < hero.x else 1.0


## 모여드는 금의 길 (순수, 시험): 앞 금의 끝에서 떠나 at으로. 모자라면 둘레를 고르게 채운다. at에서 너무 가까운 끝은 뺀다 (짧은 토막).
static func plan(at: Vector2, center: Vector2, reach: float, tips: PackedVector2Array, seed: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var from := PackedVector2Array()
	for p in tips:
		if p.distance_to(at) > reach * 0.4:
			from.append(p)
	var turn := rng.randf() * TAU
	for i in MIN_CRACKS * 2:
		if from.size() >= MIN_CRACKS:
			break
		var p := center + Vector2.from_angle(turn + TAU * i * 0.382) * reach * 0.96
		if p.distance_to(at) > reach * 0.4:
			from.append(p)
	var out: Array[PackedVector2Array] = []
	for p in from:
		var way := at - p
		var side := way.orthogonal().normalized()
		var bow := rng.randf_range(-0.16, 0.16) * way.length()  # 곧은 바퀴살이 되지 않게 저마다 휜다
		var pts := PackedVector2Array()
		for j in JOINTS + 1:
			var k := float(j) / JOINTS
			var jag := rng.randf_range(-11.0, 11.0) if j > 0 and j < JOINTS else 0.0
			pts.append(p - at + way * k + side * (bow * sin(PI * k) + jag))
		out.append(pts)
	return out


## 그만둔다 (구역 넘기): 아직 안 솟았으면 솟지 않고 금만 걷힌다.
func calm() -> void:
	if _t < gather:
		_stopped = true
		_t = gather + UP + STAND + DROP * 0.5


func life() -> float:
	return gather + UP + STAND + DROP + GONE


func _process(delta: float) -> void:
	var was := _t
	_t += delta
	if _t < gather and foe != null:
		global_position = global_position.move_toward(spot + feet, SHIFT * delta)
	if was < gather and _t >= gather and not _stopped and foe != null:
		var stays := is_instance_valid(foe) and foe.global_position.distance_to(spot) <= hold
		global_position = (foe.global_position if stays else spot) + feet  # 맞는 적의 발밑에서 솟는다 (모이는 사이 조금 밀려도)
	if was < gather and _t >= gather and not _stopped:
		_burst()
	if _slabs and _t < gather + UP + STAND:
		_clear_dust()
	_push(PUSH * lift(_t - gather) if _slabs else 0.0)
	if _t >= life():
		queue_free()
	queue_redraw()


## 바위가 다 솟은 몫 (셰이더의 risen과 같은 셈, 순수).
static func lift(t: float) -> float:
	var d := clampf((t - UP - STAND) / DROP, 0.0, 1.0)
	return (1.0 - pow(1.0 - clampf(t / UP, 0.0, 1.0), 3.0)) * (1.0 - d * d)


## 바위 위의 몸을 px만큼 받쳐 올린다. 비켜 나갔거나 제 힘으로 떠 있는 적은 그대로.
func _push(px: float) -> void:
	if not is_instance_valid(foe):
		return
	var was := _carries
	_carries = px > 0.0 and foe.health.is_alive() and (foe.global_position + feet).distance_to(global_position) <= hold and AirLook.height(foe) <= 0.0
	if _carries:
		foe.set_meta(RAISED, px)
	elif was:  # 제가 든 것만 내린다 (겹친 다른 바위의 몸은 그대로)
		if foe.sprite and not foe.health.is_alive():
			foe.sprite.position.y += raised(foe)  # 쓰러지면 자세를 더 안 고른다: 뜬 채 굳지 않게 여기서 내려놓는다
		foe.remove_meta(RAISED)
	if was != _carries:
		foe.queue_redraw()  # 그림자가 바뀐다


## 그 적의 몸이 지금 올라선 높이 (EnemySprite가 묻는다).
static func raised(e: Enemy) -> float:
	return e.get_meta(RAISED) if e.has_meta(RAISED) else 0.0


func _exit_tree() -> void:
	_push(0.0)


## 바위가 선 동안 그 앞의 흙먼지를 걷는다. 솟은 뒤에 떠오른 졸병의 먼지도 (쿵이 여섯이면 바위가 먼저 솟는다).
func _clear_dust() -> void:
	AirSlamFx.thin(foe.get_parent() if is_instance_valid(foe) else get_parent(), global_position, minf(hold, RisingRockMesh.WIDE_MOST) + 75.0, THIN)


func _burst() -> void:
	var dust := GroundDust.new()  # 밀려 나온 흙먼지: 양옆으로 낮게, 판 뒤
	add_child(dust)
	var puff := maxf(tall, RisingRockMesh.MOST * RisingRockMesh.SMALL) * 0.32  # 바위처럼 졸병·중장에게도 대장의 0.8배 아래로 안 준다
	for i in 4:
		var out := Vector2.from_angle((0.0 if i % 2 == 0 else PI) + VfxRng.range_f(-0.45, 0.45))
		dust.pop(out * puff, out, puff)
	_slabs = RisingRockSlab.stone(RisingRockMesh.mesh(RisingRockMesh.around(tall, hold / BIG, side, VfxRng.i())), ground, spot)
	for k: Array in [["up_time", UP], ["fall_at", UP + STAND], ["down_time", DROP]]:
		_slabs.set_time(k[0], k[1])
	_slabs.scale = Vector2.ONE * BIG
	add_child(_slabs)


func _draw() -> void:
	var k := clampf(_t / gather, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	if data == null:
		return
	var fade := 1.0 - clampf((_t - gather - UP - STAND) / (DROP + GONE), 0.0, 1.0)
	if fade <= 0.0:
		return
	var tint := Color(data.tint * tone, data.tint.a * fade)
	var gape := GAPE * clampf((_t - gather) / UP, 0.0, 1.0) if _slabs else 0.0
	var s := BrushStrip.new()
	for pts in _paths:
		_strip(s, pts, k, tint, gape)
	s.flush(self, data.crack_tex)


## 바깥 끝에서 발밑까지 k만큼 자란 금. 발밑이 굵다 (그림의 밑동이 발밑 쪽).
func _strip(s: BrushStrip, pts: PackedVector2Array, k: float, tint: Color, gape: float) -> void:
	var segs := pts.size() - 1
	var shown := k * segs
	s.cut()
	for i in segs + 1:
		var f := minf(float(i), shown)
		var j := clampi(int(f), 0, segs - 1)
		var at := pts[j].lerp(pts[j + 1], f - j)
		var n := (pts[j + 1] - pts[j]).normalized().orthogonal() * CRACK_W * 0.5 * lerpf(0.55, 1.0, f / segs) * (1.0 + gape * smoothstep(0.55, 1.0, f / segs))
		s.pair(at - n, at + n, 1.0 - f / segs, tint, tint)
		if float(i) >= shown:
			break
