class_name RisingRockFx
extends Node2D
## 뇌진격 몰아치기 '솟는 바위'의 그림 (32): 바깥에서 가장 센 적의 발밑으로 달려드는 금 + 거기서 갈라진 땅의 판 둘이 비스듬히 치솟았다 떨어진다.
## 판은 짝패 '무너지는 땅'의 것 그대로 (BrokenGroundFx의 그물·재질: 윗면은 그 자리 바닥, 옆면은 뇌진격의 갈라진 바위), 금은 뇌진격의 금. 새 그림 없음 (따로 그린 바위산은 뺐다, 메인 12-26).
## 그리기 둘 (금 띠 한 묶음, 판 그물 하나)과 흙먼지. 모두 몸 아래 층: 판은 적의 양옆 앞에서 솟고 몸을 덮지 않는다.
## 시간은 게임 시간이라 멈칫에 같이 선다. 그림뿐, 판정·피해는 RisingRockRun.

const UP := 0.06    ## 판이 다 솟는 시간 (초)
const STAND := 0.25  ## 솟은 채 서 있는 시간 (0.12초는 완성 옆에서 안 보였다, 메인 12-27)
const DROP := 0.08  ## 떨어져 꽂히는 시간
const GONE := 0.09   ## 꽂힌 판과 금이 걷히는 시간: 솟음부터 다 해서 0.48초
const SHIFT := 1600.0  ## 다시 고른 자리로 금이 옮겨 가는 빠르기 (px/초)
const MIN_CRACKS := 5
const JOINTS := 7
const CRACK_W := 46.0
const LEAST := 92.0
const MOST := 210.0  ## 대장의 키 (이보다 커도 바위는 안 큰다)
const SMALL := 0.8   ## 졸병·중장에게도 바위의 키는 대장에게 솟는 키의 이 몫보다 작지 않다 (폭은 맞는 자리까지) (메인 12-26)
const FRONT := 16.0   ## 발밑보다 이만큼(px) 앞에서 솟는다: 밑동이 몸에 안 가린다 (등 뒤에서 솟게 했더니 끝만 보였다, 메인 12-27)
const BODY := 0.52  ## 몸의 반 폭 = 키의 이 몫: 판은 그 바깥에 선다 (몸에 가리는 판은 그리지 않는다, 메인 12-26)
const WIDE := 0.62  ## 판 하나의 폭 = 키의 이 몫 (WIDE_MOST까지, 땅에서는 맞는 자리까지)
const INNER := 8.0  ## 판은 발밑의 제 쪽에만 (px): 가운데를 넘은 귀퉁이는 셰이더가 반대쪽으로 기울여 찢어진다
const WIDE_MOST := 124.0
## 판 둘 [가운데 각, 벌어진 반각 (도), 솟는 높이 (적 키의 몫)]: 큰 판은 영웅 반대쪽 옆 (영웅 뒤에 가려 안 보였다, 메인 12-27), 낮은 판은 영웅 쪽 앞.
const SLABS := [[38.0, 58.0, 1.3], [142.0, 42.0, 0.65]]


## 앞쪽 바깥 모서리가 높이 들리고 뒤쪽은 땅에 물린 판: 갈라진 돌 옆면이 보는 쪽으로 선다 (뒤 끝이 들리면 바닥과 같은 윗면만 보여 솟은 줄 몰랐다, 12-26).
class Slab extends BrokenGround.Plate:
	func tilt(v: Vector2) -> float:
		return clampf(0.48 + 0.6 * (v - at).dot(up_way()) / size, 0.02, 1.0)

	func up_way() -> Vector2:
		return Vector2(way.x * 0.7, 0.8).normalized()


var foe: Enemy
var hero := Vector2.ZERO  # 기술을 낸 자리
var spot := Vector2.ZERO  # 솟을 자리: 고른 순간의 발밑 (뛰어 나가면 빗나간다)
var gather := 0.35  ## 금이 다 모여드는 시간
var tall := 90.0
var side := 1.0  ## 큰 판이 서는 쪽: 영웅이 왼쪽이면 오른쪽 (1), 오른쪽이면 왼쪽 (-1)
var hold := INF  ## 땅에 선 바위의 끝 = 맞는 자리의 끝 (px)
var data: EarthCrackData
var ground: Node  # 무대 바닥을 찾는 자리 (FxLayer)
var _paths: Array[PackedVector2Array] = []  # 바깥 끝 → 발밑 (노드 = 발밑이 원점)
var _t := 0.0
var _stopped := false
var _slabs: BrokenGroundFx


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
	var at := p_foe.global_position
	fx._paths = plan(at, center, reach, tips, VfxRng.i())
	ctx.add_to_world(fx, at)
	return fx


## 맞을 적 (고른 적이 먼저 쓰러지면 다시): 바위 크기도 그 적에게 맞추고, 금은 SHIFT 빠르기로 옮겨 간다.
func aim(p_foe: Enemy) -> void:
	foe = p_foe
	spot = p_foe.global_position
	tall = clampf(-GuardIcon.head_top(p_foe, GuardIconData.get_default()), LEAST, MOST)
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
		global_position = global_position.move_toward(spot, SHIFT * delta)
	if was < gather and _t >= gather and not _stopped and foe != null:
		global_position = spot
	if was < gather and _t >= gather and not _stopped:
		_burst()
	if _t >= life():
		queue_free()
	queue_redraw()


func _burst() -> void:
	var dust := GroundDust.new()  # 밀려 나온 흙먼지: 양옆으로 낮게, 판 뒤
	add_child(dust)
	for i in 4:
		var out := Vector2.from_angle((0.0 if i % 2 == 0 else PI) + VfxRng.range_f(-0.45, 0.45))
		dust.pop(out * tall * 0.3, out, tall * 0.3)
	_slabs = BrokenGroundFx.piece(slabs(tall, hold, side), ground, spot)
	for k: Array in [["up_time", UP], ["fall_at", UP + STAND], ["down_time", DROP]]:
		_slabs.set_time(k[0], k[1])
	_slabs.set_time(&"stone", 0.8)
	add_child(_slabs)


## 솟는 판 둘 (순수, 시험): 키가 high인 몸의 양옆 바깥에 부채꼴로 (큰 판이 p_side 쪽), 앞쪽 바깥 모서리가 든다. 키는 SMALL 아래로 안 줄고, 바닥에서는 옆으로 p_hold를 넘지 않게 몸 쪽으로 당기되 가운데(INNER)를 넘지 않는다.
static func slabs(high: float, p_hold := INF, p_side := 1.0) -> Array[BrokenGround.Plate]:
	var out: Array[BrokenGround.Plate] = []
	var big := maxf(high, MOST * SMALL)
	var r := minf(minf(big * WIDE, WIDE_MOST), p_hold)
	for sl: Array in SLABS:
		var p := Slab.new()
		var mid := deg_to_rad(sl[0])
		var half := deg_to_rad(sl[1])
		p.way = Vector2.from_angle(mid) * Vector2(p_side, 1.0)
		var foot := p.way * maxf(minf(high * BODY - r * 0.4, p_hold - r), 0.0) + Vector2(0.0, FRONT)  # 안쪽 끝만 몸 밑에 물린다
		p.at = foot + p.way * r * 0.6
		p.high = minf(big * float(sl[2]), BrokenGroundFx.TOP)
		p.shape = PackedVector2Array([foot + p.way * r * 0.12])
		for i in 5:
			var k := i / 2.0 - 1.0
			p.shape.append(foot + Vector2.from_angle(mid + half * k) * Vector2(p_side, 1.0) * r * [0.72, 0.8, 1.0, 0.86, 0.66][i])  # 가운데가 뾰족한 조각: 네모난 상자로 읽히지 않게
		var out_x := signf(p.way.x)
		for i in p.shape.size():
			p.shape[i].x = out_x * maxf(p.shape[i].x * out_x, INNER)
		for v in p.shape:
			p.size = maxf(p.size, absf((v - p.at).dot(p.up_way())))
		out.append(p)
	return out


func _draw() -> void:
	var k := clampf(_t / gather, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	if data == null:
		return
	var fade := 1.0 - clampf((_t - gather - UP - STAND) / (DROP + GONE), 0.0, 1.0)
	if fade <= 0.0:
		return
	var tint := Color(data.tint, data.tint.a * fade)
	var s := BrushStrip.new()
	for pts in _paths:
		_strip(s, pts, k, tint)
	s.flush(self, data.crack_tex)


## 바깥 끝에서 발밑까지 k만큼 자란 금. 발밑이 굵다 (그림의 밑동이 발밑 쪽).
func _strip(s: BrushStrip, pts: PackedVector2Array, k: float, tint: Color) -> void:
	var segs := pts.size() - 1
	var shown := k * segs
	s.cut()
	for i in segs + 1:
		var f := minf(float(i), shown)
		var j := clampi(int(f), 0, segs - 1)
		var at := pts[j].lerp(pts[j + 1], f - j)
		var n := (pts[j + 1] - pts[j]).normalized().orthogonal() * CRACK_W * 0.5 * lerpf(0.55, 1.0, f / segs)
		s.pair(at - n, at + n, 1.0 - f / segs, tint, tint)
		if float(i) >= shown:
			break
