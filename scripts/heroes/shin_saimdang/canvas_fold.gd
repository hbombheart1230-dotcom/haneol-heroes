class_name CanvasFold
extends Node2D
## 화폭 '더 넓게' (32): 넓은 종이의 네 가장자리가 안으로 접힌다. 반경 안에 적이 이미 다 들어와 넓게 1~3장이 헛패였다 (40명 재기, 메인 12-25).
## 접히는 끝이 지나간 적은 한 번 더 맞고 반경 절반 안쪽까지만 쓸려 와 잠깐 비틀거린다. 대장·중장은 맞기만 하고 끌리지 않는다.
## 영웅 몸 가까이(clear)로는 끌지 않는다. 곧은 종이 귀 넷이 좌우 먼저, 위아래 나중에 접힌다 (오그라드는 고리로 보이지 않게).
## 그림은 있는 붓 결 둘 (종이 = ink_wash_rect, 먹 테 = brush_line), 적 아래 층 (SkillArtLayer). 수치는 CanvasSkill의 fold_*.

const PAPER := preload("res://assets/vfx/ink_wash_rect.png")
const EDGE := preload("res://assets/vfx/brush_line.png")
const SIDES: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
const TILT: Array[float] = [0.05, -0.04, -0.05, 0.03]  ## 손으로 접은 듯 귀마다 조금 비뚤게 (라디안, 그림만)
const LEAD := 0.03       ## 마지막 타 직전에 쓸릴 적을 정한다 (마지막 타에 밖으로 밀린 적을 도로 끌지 않게)
const KEEP_ROWS := 0.3   ## 쓸려 온 적이 한 줄로 겹치지 않게 남기는 앞뒤 간격의 몫
const HALF := 0.72       ## 종이 귀 길이의 끝 (반경의 몫): 네 귀가 만나는 대각선까지
const REST := 0.4        ## 다 접힌 뒤 머무는 초
const DRY := 0.3
const SHEET := 0.2       ## 바닥 종이의 진하기 (화폭의 먹 소용돌이가 그 밑에 그대로 보이게)
const SHEET_IN := 0.16  ## 접히기 전에 종이가 깔리는 초

var ctx: SkillContext
var sk: CanvasSkill
var r := 300.0
var land := 1.0  ## 접힌 끝이 닿는 자리 (반경의 몫)
var wait := 0.84
var _t := 0.0
var _picked := false
var _foes: Array[Dictionary] = []  ## {id, side, from}


static func start(p_ctx: SkillContext, p_sk: CanvasSkill, center: Vector2, p_r: float, cards: int) -> CanvasFold:
	var to := land_of(p_sk, cards)
	if p_ctx == null or to >= 1.0:
		return null
	var n := CanvasFold.new()
	n.ctx = p_ctx
	n.sk = p_sk
	n.r = p_r
	n.land = to
	n.wait = p_sk.delay
	p_ctx.add_to_world(n, center)
	return n


## 넓게 n장에서 접힌 끝이 닿는 자리 (반경의 몫, 1 = 안 접힘). 순수 계산.
static func land_of(p_sk: CanvasSkill, cards: int) -> float:
	return p_sk.fold_land[mini(cards, p_sk.fold_land.size()) - 1] if cards > 0 and not p_sk.fold_land.is_empty() else 1.0


## 어느 귀 밑인가 (SIDES 번호).
static func side_of(rel: Vector2) -> int:
	var best := 0
	for i in SIDES.size():
		if rel.dot(SIDES[i]) > rel.dot(SIDES[best]):
			best = i
	return best


## 화폭 가운데에서 본 자리 rel의 적이 접히는 가장자리 밑인가.
static func under(rel: Vector2, p_r: float, p_land: float) -> bool:
	return p_land < 1.0 and rel.dot(SIDES[side_of(rel)]) > p_r * p_land


## 귀 i가 접힌 정도 0~1 (좌우가 먼저).
func folded(i: int) -> float:
	return clampf((_t - wait - sk.fold_gap * floorf(i / 2.0)) / maxf(sk.fold_secs, 0.01), 0.0, 1.0)


## 귀 i의 움직이는 끝 (가운데에서 px): 접는 금 둘레로 넘어간다.
func edge(i: int) -> float:
	var lo := r * land
	return (r + lo) * 0.5 + (r - lo) * 0.5 * cos(PI * folded(i))


func _physics_process(delta: float) -> void:
	_t += delta
	if not _picked and _t >= wait - LEAD:
		_pick()
	if _picked:
		_sweep()
	if _t >= wait + sk.fold_gap + sk.fold_secs + REST + DRY:
		queue_free()
	queue_redraw()


func _pick() -> void:
	_picked = true
	for en in ctx.enemies_in_radius(global_position, r):
		var rel := en.global_position - global_position
		if en.health.is_alive() and under(rel, r, land):
			_foes.append({"id": en.get_instance_id(), "side": side_of(rel), "from": rel.dot(SIDES[side_of(rel)]), "hit": false})


func _sweep() -> void:
	for f in _foes:
		var i: int = f["side"]
		var k := folded(i)
		if k <= 0.0 or (k >= 1.0 and bool(f.get("done", false))):
			continue
		var en := instance_from_id(int(f["id"])) as Enemy
		if en == null or en.is_queued_for_deletion() or not en.health.is_alive():
			continue
		var at := edge(i)
		if at > float(f["from"]):
			continue  # 종이 끝이 아직 이 적에 닿지 않았다
		if not bool(f["hit"]):
			f["hit"] = true
			_strike(en)
			if not is_instance_valid(en) or not en.health.is_alive():
				continue
		if not CritterSwat.is_boss_tier(en) and not AirJuggle.flying(en):
			_drag(en, i, maxf(at, stop_at(float(f["from"]))))
		f["done"] = k >= 1.0


## 처음 자리 from의 적이 쓸려 가 멈추는 자리 (앞뒤 간격을 조금 남긴다).
func stop_at(from: float) -> float:
	return r * land + maxf(from - r * land, 0.0) * KEEP_ROWS


func _strike(en: Enemy) -> void:
	var big := CritterSwat.is_boss_tier(en)
	ctx.tick_hit(en, maxi(roundi(sk.damage * sk.damage_mult * (sk.fold_boss if big else sk.fold_share)), 1))
	if en.health.is_alive() and not big and en._stun_left < sk.fold_stun:
		en.stun(sk.fold_stun)  # 이어 칠 틈


## 귀 i 쪽 거리 goal까지 안으로 당긴다. 벽은 막고 (적끼리는 비집고), 영웅 둘레 fold_clear 안으로는 들이지 않는다.
func _drag(en: Enemy, i: int, goal: float) -> void:
	var n := SIDES[i]
	var step := (en.global_position - global_position).dot(n) - goal
	if step <= 0.0:
		return
	var move := -n * step
	if is_instance_valid(ctx.player):
		move *= clear_share(en.global_position, move, ctx.player.global_position, sk.fold_clear)
	var mask := en.collision_mask
	en.collision_mask = mask & ~en.collision_layer
	en.move_and_collide(move)
	en.collision_mask = mask


## at에서 move만큼 갈 때 영웅 둘레 clear에 닿기 전까지의 몫 (0~1). 이미 안이면 멀어지는 쪽으로만. 순수 계산.
static func clear_share(at: Vector2, move: Vector2, hero: Vector2, clear: float) -> float:
	if clear <= 0.0:
		return 1.0
	if at.distance_to(hero) <= clear:
		return 1.0 if move.dot(at - hero) >= 0.0 else 0.0
	var k := Geometry2D.segment_intersects_circle(at, at + move, hero, clear)
	return k if k >= 0.0 else 1.0


## 바닥에 옅은 종이 한 장, 그 네 귀가 접는 금을 넘어 안으로 눕는다 (앞면 = 종이빛, 뒷면 = 연보라). 끝에 먹 선.
func _draw() -> void:
	if sk == null or _t < wait - SHEET_IN:
		return
	var fade := clampf((wait + sk.fold_gap + sk.fold_secs + REST + DRY - _t) / DRY, 0.0, 1.0)
	var seen := fade * clampf((_t - wait + SHEET_IN) / SHEET_IN, 0.0, 1.0)
	var half := r * minf(sqrt(maxf(1.0 - land * land, 0.0)), HALF)
	var crease := r * (1.0 + land) * 0.5
	for turn in 2:  # 바닥 종이 (가로세로 한 번씩: 십자로 펴진 종이)
		draw_set_transform(Vector2.ZERO, PI * 0.5 * turn, Vector2.ONE)
		_band(PAPER, crease, -crease, half, Color(sk.fold_paper, SHEET * seen))
	for pass_i in 3:  # 그림자, 종이 귀, 먹 선 (같은 그림끼리 모아 그리기를 묶는다)
		for i in SIDES.size():
			var k := folded(i)
			var s := edge(i)
			var lift := sin(PI * k)  # 종이가 서 있는 정도
			draw_set_transform(Vector2.ZERO, SIDES[i].angle() + PI * 0.5 + TILT[i], Vector2.ONE)
			if pass_i == 0 and k > 0.0:
				_band(PAPER, crease, minf(s, crease) - 4.0 - 30.0 * lift, half, Color(sk.fold_ink, 0.45 * seen))
			elif pass_i == 1:
				_band(PAPER, crease, s, half, Color((sk.fold_paper if k < 0.5 else sk.fold_back).lerp(sk.fold_ink, 0.3 * lift), seen))
			elif pass_i == 2 and k > 0.0:
				var reach := lerpf(half, minf(half, r * land), k)  # 다 접히면 이웃 귀의 선과 만나는 데서 멈춘다 (창틀처럼 엇갈리지 않게)
				_band(EDGE, s - 4.0, s + 4.0, reach * 1.02, Color(sk.fold_ink, 0.9 * seen))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 가운데에서 a~b 거리에 가로로 누운 띠 (지금 변환의 -y가 바깥, 그림의 긴 쪽 = 귀의 길이).
func _band(tex: Texture2D, a: float, b: float, half: float, c: Color) -> void:
	draw_texture_rect(tex, Rect2(-half, -maxf(a, b), half * 2.0, absf(b - a)), false, c)
