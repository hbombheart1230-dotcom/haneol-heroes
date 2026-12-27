class_name CanvasSwirl
extends Node2D
## 화폭 '더 넓게' (32): 넓은 화폭의 가장자리에서 먹이 안으로 휘감기며 적을 끌어온다. 반경 안에 적이 이미 다 들어와 넓게 1~3장이 헛패였다 (40명 재기, 메인 12-25).
## 먹이 지나간 적은 한 번 더 맞고 반경 절반쯤까지만 비껴 쓸려 와 잠깐 비틀거린다. 대장·중장은 맞기만 하고, 붙박이 물체도 끌리지 않는다.
## 영웅 몸 가까이(curl_clear)로는 끌지 않는다. 그림은 사임당의 먹 획(dash_ink)을 휘어 만든 가닥 3~5, 그리기 한 번, 적 아래 층 (SkillArtLayer). 수치는 CanvasSkill의 curl_*.

const INK := preload("res://assets/vfx/dash_ink.png")
const PETAL_INK := preload("res://shaders/petal_ink.gdshader")  ## 먹은 짙게, 꽃잎만 분홍 (FxWarmupLayer가 미리 데운다)
const LEAD := 0.03       ## 마지막 타 직전에 쓸릴 적을 정한다 (마지막 타에 밖으로 밀린 적을 도로 끌지 않게)
const KEEP_ROWS := 0.3   ## 쓸려 온 적이 한 줄로 겹치지 않게 남기는 앞뒤 간격의 몫
const LATE := 0.06       ## 다 감긴 뒤에도 마저 끌어 주는 초
const ENEMY_BODY := 2    ## 적 몸의 충돌 층 (적끼리는 비집고 지나간다, 벽은 막는다)
const DRY := 0.3         ## 다 감긴 뒤 번지며 마르는 초
const DONE_DRY := 0.5    ## 완성의 먹은 더 오래 남아 마른다
const DONE_WIDE := 1.35  ## 완성: 같은 먹 가닥이 더 굵고 진하게, 한 바퀴를 이어 돈다 (화폭 완성의 무게, 메인 12-26)
const DONE_TAIL := 2.3
const DONE_DARK := 0.84
const STEPS := 18        ## 가닥 하나의 마디
const TURN := 2.0        ## 가닥 머리가 도는 각
const ARMS: Array[Vector3] = [Vector3(0.2, 1.0, 0.0), Vector3(2.35, 1.12, 0.02), Vector3(4.3, 0.88, 0.04), Vector3(1.3, 0.8, 0.05), Vector3(5.4, 0.74, 0.03)]  ## 자리 각, 크기, 늦음 (고르지 않게)

var ctx: SkillContext
var sk: CanvasSkill
var r := 300.0
var land := 1.0  ## 먹이 닿는 끝 (반경의 몫)
var arms := 3
var wait := 0.84
var whole := false  ## 완성
var _t := 0.0
var _gen := 0  ## 펼친 구역의 번호 (CastLife)
var _spin := 0.0
var _picked := false
var _foes: Array[Dictionary] = []  ## {id, from, ang, stop, turn, hit}


static func start(p_ctx: SkillContext, p_sk: CanvasSkill, center: Vector2, p_r: float, cards: int) -> CanvasSwirl:
	var to := land_of(p_sk, cards)
	if p_ctx == null or to >= 1.0:
		return null
	var n := CanvasSwirl.new()
	n.ctx = p_ctx
	n.sk = p_sk
	n._gen = CastLife.zone_of(p_ctx)
	n.r = p_r
	n.land = to
	n.arms = clampi(cards + 2, 3, ARMS.size())
	n.wait = p_sk.delay
	n.whole = SkillRows.flair_of(p_sk.vfx_level) > 2
	n.material = ShaderMaterial.new()
	(n.material as ShaderMaterial).shader = PETAL_INK
	n._spin = VfxRng.range_f(0.0, TAU)
	p_ctx.add_to_world(n, center)
	return n


## 넓게 n장에서 먹이 닿는 끝 (반경의 몫, 1 = 안 감긴다). 순수 계산.
static func land_of(p_sk: CanvasSkill, cards: int) -> float:
	return p_sk.curl_land[mini(cards, p_sk.curl_land.size()) - 1] if cards > 0 and not p_sk.curl_land.is_empty() else 1.0


## 화폭 가운데에서 본 자리 rel이 감기는 가장자리인가.
static func under(rel: Vector2, p_r: float, p_land: float) -> bool:
	return p_land < 1.0 and rel.length() > p_r * p_land


## 끌리는 적인가: 대장·중장, 붙박이 물체(깃발·방패·목책·필살 답 물체 = 밀림 배율 0), 솟는 중·숨은 중·공중은 아니다.
static func draggable(en: Enemy) -> bool:
	if CritterSwat.is_boss_tier(en) or (en.data and en.data.knockback_scale <= 0.01):
		return false
	return not (AirJuggle.flying(en) or EnemyLeap.is_hidden(en) or SpawnEntry.rising(en))


## 감긴 정도 0~1 (처음에 확, 끝에서 눌러앉는다).
func curled(late: float = 0.0) -> float:
	var k := clampf((_t - wait - late) / maxf(sk.curl_secs, 0.01), 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


func dry_secs() -> float:
	return DONE_DRY if whole else DRY


## 먹의 앞 (가운데에서 px).
func front() -> float:
	return r * lerpf(1.0, land, curled())


func _physics_process(delta: float) -> void:
	if CastLife.over(ctx, _gen):  # 영웅이 쓰러졌거나 구역을 넘겼다: 새 구역의 적을 치거나 끌지 않는다
		queue_free()
		return
	_t += delta
	if not _picked and _t >= wait - LEAD:
		_pick()
	if _picked and _t >= wait and _t <= wait + sk.curl_secs + LATE:
		_sweep(delta)
	if _t >= wait + sk.curl_secs + dry_secs() + 0.05:
		queue_free()
	queue_redraw()


func _pick() -> void:
	_picked = true
	for en in ctx.enemies_in_radius(global_position, r):
		var rel := en.global_position - global_position
		if not en.health.is_alive() or SpawnEntry.rising(en) or not under(rel, r, land) or (sk.only_seen() and not StrongestFoe.seen(en)):
			continue
		var from := rel.length()
		var stop := minf(stop_at(from) + r * FightRng.range_f(-0.04, 0.1), from)  # 자로 잰 줄로 서지 않게
		var turn := sk.curl_turn * FightRng.range_f(0.3, 1.0) * clampf((from - stop) / (r * sk.curl_turn_at), 0.0, 1.0)  # 조금 끌리면 조금만 돈다
		_foes.append({"id": en.get_instance_id(), "from": from, "ang": rel.angle(), "hit": false, "gone": false, "stop": stop, "turn": turn})


func _sweep(delta: float) -> void:
	var at := front()
	var most := r * (1.0 - land) / maxf(sk.curl_secs, 0.01) * 3.0 * delta  # 한 틱에 갈 수 있는 거리: 막혔다 풀려도 순간이동하지 않는다
	for f in _foes:
		var from: float = f["from"]
		if at > from and curled() < 1.0:
			continue  # 먹이 아직 이 적에 닿지 않았다
		var en := instance_from_id(int(f["id"])) as Enemy
		if en == null or en.is_queued_for_deletion() or not en.health.is_alive():
			continue
		if not bool(f["hit"]):
			f["hit"] = true
			if en.global_position.distance_to(global_position) > r + SkillContext.edge_of(en):
				f["gone"] = true  # 그사이 화폭 밖으로 나갔다 (돌진한 대장)
				continue
			_strike(en)
			if not is_instance_valid(en) or not en.health.is_alive():
				continue
		if bool(f["gone"]) or not draggable(en):
			continue
		var stop: float = f["stop"]
		var far := clampf(at, stop, from)
		var k := (from - far) / maxf(from - stop, 1.0)
		_drag(en, global_position + Vector2.from_angle(float(f["ang"]) + float(f["turn"]) * k) * far, most)


## 처음 거리 from의 적이 쓸려 가 멈추는 거리 (앞뒤 간격을 조금 남긴다).
func stop_at(from: float) -> float:
	return r * land + maxf(from - r * land, 0.0) * KEEP_ROWS


func _strike(en: Enemy) -> void:
	var big := CritterSwat.is_boss_tier(en)
	ctx.tick_hit(en, maxi(roundi(sk.power() * (sk.curl_boss if big else sk.curl_share)), 1))
	if is_instance_valid(en) and en.health.is_alive() and not big and en._stun_left < sk.curl_stun:
		en.stun(sk.curl_stun)  # 이어 칠 틈


## goal 쪽으로 한 틱에 most까지 당긴다. 벽은 막고 (적끼리는 비집고), 영웅 둘레 curl_clear 안으로는 들이지 않는다.
func _drag(en: Enemy, goal: Vector2, most: float) -> void:
	var move := (goal - en.global_position).limit_length(most)
	if is_instance_valid(ctx.player):
		move *= clear_share(en.global_position, move, ctx.player.global_position, sk.curl_clear)
	if move.length_squared() < 0.01:
		return
	var mask := en.collision_mask
	en.collision_mask = mask & ~ENEMY_BODY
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


## 먹 가닥들: 머리가 바깥에서 안으로 돌아 들고, 다 감기면 꼬리부터 번지며 마른다. 모두 한 그물 (그리기 한 번).
func _draw() -> void:
	if sk == null or _t < wait:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var tint := Color(sk.curl_tint.r * DONE_DARK, sk.curl_tint.g * DONE_DARK, sk.curl_tint.b * DONE_DARK) if whole else sk.curl_tint
	for i in arms:
		var late := ARMS[i].z
		var e := curled(late)
		if e <= 0.0:
			continue
		var size := ARMS[i].y
		var dry := clampf((_t - wait - late - sk.curl_secs) / dry_secs(), 0.0, 1.0)
		var wide := r * sk.curl_width * size * lerpf(0.55, 1.0, minf(e * 2.0, 1.0)) * (1.0 + 0.25 * dry) * (DONE_WIDE if whole else 1.0)
		var base := pts.size()
		for j in STEPS + 1:
			var u := float(j) / STEPS  # 0 꼬리 → 1 머리
			var back := (1.0 - u) * (DONE_TAIL if whole else 1.75) * size
			var s := e - back / TURN  # 길 위의 자리 (0 아래 = 아직 가장자리 밖)
			var far := r * (1.0 - (1.0 - land) * pow(maxf(s, 0.0), 1.15) + 0.1 * maxf(-s, 0.0))
			var dir := Vector2.from_angle(_spin + ARMS[i].x + TURN * e - back)
			var a := minf(e * 4.0, 1.0) * clampf(1.0 - (dry * 1.5 - u * 0.5), 0.0, 1.0)
			for side in 2:
				pts.append(dir * (far + wide * (0.5 - side)))
				uvs.append(Vector2(u, side))
				cols.append(Color(tint, a))
			if j < STEPS:
				var q := base + j * 2
				idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), INK.get_rid())
