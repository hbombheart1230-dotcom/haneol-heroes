class_name BreakableField
extends Node2D
## 무대에 흩어진 부서지는 물건: 대시로 뚫거나 근접 공격이 닿으면 깨지고, 확률로 탕약(체력 회복)이 떨어진다.
## 깨진 물건은 respawn_time 뒤 다른 곳에 다시 생긴다. 수치는 BreakableData (무대마다 StageTheme.breakable).

signal broken(pos: Vector2, dropped: bool)
signal potion_taken(pos: Vector2, healed: int)

@export var player: Player
@export var fx: FxLayer
## 탕약이 떨어질 때 빛기둥, 마실 때 터짐·글자.
@export var reward_fx: RewardFx
## 근접 공격이 물건도 깨게 (부채꼴 안).
@export var auto_attack: AutoAttack
## 막히는 장애물 안에는 놓지 않는다 (Main이 무대마다 Arena.obstacles를 넣어 준다).
var obstacles: Obstacles

var data: BreakableData
var area: Rect2
## 놓인 물건 위치, 깨진 뒤 다시 생길 때까지 남은 시간들, 바닥의 탕약 {pos, age}.
var jars: PackedVector2Array = PackedVector2Array()
var respawns: PackedFloat32Array = PackedFloat32Array()
var potions: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
## 탕약 등급 뽑기는 따로 (같은 판 씨앗에서 갈라 씀): 놓는 자리 차례를 건드리지 않아 회복 확률만 바뀐다.
var heal_rng := RandomNumberGenerator.new()
const HEAL_SEED_SALT := 0x7A6B
## 판 씨앗에서 이 물건들 몫을 가를 때 (FightRng.fork). 예전엔 전장마다 고정된 씨앗이라 첫 항아리의 결과가 어느 판이나 같았다 (12-24).
const SEED_SALT := 0x3A52
var _t: float = 0.0
## 항아리·약사발이 바뀔 때마다 1씩 (그때만 다시 그린다), 약사발이 있을 때만 초당 20번 (흔들림·김·깜빡임).
## 2026-12-03 사용자 '끊김 부르는 배경 움직임은 최소로': 예전엔 매 물리 걸음 다시 그렸고 항아리 고리도 반짝였다.
var _version: int = 0
var _drawn: int = -1
var _pace := RedrawPace.new()
## 체력이 이 몫 아래인데 아직 부술 물건이 있으면 처음 안내를 한 번 부른다 (물건을 부순 적이 있으면 안 뜬다).
const TIP_HP := 0.6
var _told := false


func _ready() -> void:
	if auto_attack:
		auto_attack.melee_swung.connect(_on_melee_swung)


## 무대를 열 때: 물건을 새로 놓는다. data가 없으면 비운다.
func setup(d: BreakableData, r: Rect2, seed_value: int = 0) -> void:
	data = d
	area = r
	rng.seed = seed_value
	heal_rng.seed = seed_value ^ HEAL_SEED_SALT
	jars = PackedVector2Array()
	respawns = PackedFloat32Array()
	potions.clear()
	_version += 1
	if d:
		for i in d.count:
			_place()
	queue_redraw()


## 빈자리 고르기: 영역 안, 시작 원 밖, 다른 물건·영웅과 min_gap 이상. 30번 안에 못 찾으면 가장 덜 붐비는 곳.
static func pick_spot(r: RandomNumberGenerator, rect: Rect2, avoid: PackedVector2Array, gap: float, clear: float,
		blocked: Callable = Callable()) -> Vector2:
	var best := rect.get_center()
	var best_d := -1.0
	for i in 30:
		var p := Vector2(r.randf_range(rect.position.x, rect.end.x), r.randf_range(rect.position.y, rect.end.y))
		if p.length() < clear or (blocked.is_valid() and blocked.call(p)):
			continue
		var d := INF
		for q in avoid:
			d = minf(d, p.distance_to(q))
		if d >= gap:
			return p
		if d > best_d:
			best_d = d
			best = p
	return best


func _place() -> void:
	var avoid := jars.duplicate()
	if player:
		avoid.append(player.global_position)
	var poly := walk_poly()
	var blocked := func(p: Vector2) -> bool:
		return (obstacles != null and obstacles.blocks(p, data.radius)) or (poly.size() >= 3 and not WalkArea.contains(poly, p))
	jars.append(walkable(pick_spot(rng, area, avoid, data.min_gap, data.clear_radius, blocked)))
	_version += 1


## 지금 걸을 수 있는 곳 (영웅의 walk_area — 구역을 넘으면 그 구역 것, 비면 영역 사각만).
func walk_poly() -> PackedVector2Array:
	return player.walk_area if player else PackedVector2Array()


## 걸을 수 있는 곳 안으로 당긴 자리 (물건·탕약이 못 가는 곳에 생기지 않게 — 시험판 13 초충도 2구역 꽃밭 아래 탕약):
## 다각형 안으로, 막는 것(Obstacles 원) 안이면 원 밖으로 밀고 다시 다각형 안으로.
func walkable(p: Vector2) -> Vector2:
	var poly := walk_poly()
	var q := WalkArea.clamp_point(poly, p) if poly.size() >= 3 else p
	if obstacles:
		for c in obstacles.circles:
			var o := Vector2(c.x, c.y)
			if q.distance_to(o) < c.z:
				q = o + ((q - o).normalized() if q.distance_to(o) > 0.5 else Vector2.DOWN) * (c.z + 1.0)
				if poly.size() >= 3:
					q = WalkArea.clamp_point(poly, q)
	return q


## 구역을 넘은 뒤 (ZoneHop._apply, 막는 것을 새로 세운 뒤): 새 구역의 걸을 수 없는 곳·막는 것 안에 남은 물건은 다시 놓고, 바닥 탕약은 안으로 당긴다.
func refit() -> void:
	if data == null:
		return
	var poly := walk_poly()
	if poly.size() < 3:
		return
	var n := 0
	for i in range(jars.size() - 1, -1, -1):
		if not WalkArea.contains(poly, jars[i]) or (obstacles != null and obstacles.blocks(jars[i], data.radius)):
			jars.remove_at(i)
			n += 1
	for i in n:
		_place()
	for pt in potions:
		pt.pos = walkable(pt.pos)
	_version += 1  # 한가한 틀: 다시 그리기는 판 번호로 (queue_redraw 대신)


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if data == null:
		return
	_t += delta
	if not _told and not jars.is_empty() and player and player.health and player.health.current > 0 \
			and player.health.current < player.health.max * TIP_HP:
		_told = true
		FirstTimeTip.notify(&"low_hp_thing")
	for i in range(respawns.size() - 1, -1, -1):
		respawns[i] -= delta
		if respawns[i] <= 0.0:
			respawns.remove_at(i)
			_place()
	if player and player.is_dashing():
		for i in range(jars.size() - 1, -1, -1):
			if jars[i].distance_to(player.global_position) <= data.radius + 24.0:
				break_at(i)
	for i in range(potions.size() - 1, -1, -1):
		potions[i].age += delta
		if player and (potions[i].pos as Vector2).distance_to(player.global_position) <= data.pickup_radius:
			_drink(i)
		elif potions[i].age >= data.potion_lifetime:
			potions.remove_at(i)
			_version += 1
	if _version != _drawn or (not potions.is_empty() and _pace.due(delta)):
		_drawn = _version
		queue_redraw()


func _on_melee_swung(direction: Vector2, _hits: int) -> void:
	if data == null or player == null or auto_attack == null:
		return
	var s := auto_attack.stats()
	var half := deg_to_rad(s.melee_arc_degrees) * 0.5
	for i in range(jars.size() - 1, -1, -1):
		var to := jars[i] - player.global_position
		if to.length() <= s.melee_range + data.radius and absf(direction.angle_to(to)) <= half:
			break_at(i)


func break_at(i: int) -> void:
	var p := jars[i]
	jars.remove_at(i)
	_version += 1
	respawns.append(data.respawn_time)
	var dropped := rng.randf() < data.drop_chance
	if dropped:
		var at := walkable(p)  # 탕약은 걸을 수 있는 곳에 (물건이 가장자리 밖에 걸쳐 있어도)
		potions.append({"pos": at, "age": 0.0, "tier": data.pick_heal_tier(heal_rng)})
		if reward_fx:
			reward_fx.land(at, POTION_COLOR)
	if fx:
		fx.add_ring(p, data.radius * 2.0, 0.3, Ink.INK)
		fx.add_spark(p, Ink.PAPER)
	if Feedback.instance:
		Feedback.instance.play(&"hit")
	FirstTimeTip.notify(&"thing_broken")  # 스스로 부숴 봤다: 안내가 필요 없다 (줄 서 있던 것도 빠진다)
	broken.emit(p, dropped)


func _drink(i: int) -> void:
	var p: Vector2 = potions[i].pos
	var tier: int = potions[i].get("tier", 0)
	potions.remove_at(i)
	_version += 1
	var healed := 0
	if player and player.health:
		healed = ceili(player.health.max * data.heal_fraction_of(tier))
		player.health.heal(healed)
	if fx:
		fx.add_ring(p, 70.0, 0.4, Color(0.45, 0.8, 0.45))
	if reward_fx:
		reward_fx.pickup(p, POTION_COLOR, "+%d" % healed, "체력 회복")
	if Feedback.instance:
		Feedback.instance.play(&"magic")
		Feedback.instance.haptic(40, 0.6)
	potion_taken.emit(p, healed)


func _draw() -> void:
	if data == null:
		return
	if data.texture:
		var ts := data.texture.get_size()
		var size := Vector2(ts.x / ts.y * data.display_height, data.display_height)
		for p in jars:  # 발밑 금빛 고리는 뺌 (12-24: 뜻 모를 바닥 표시 — 바닥 그림자가 놓인 자리를 말해 준다)
			PropShadow.draw(self, data.texture, StageProps.picture_rect(p, size))  # 구워 둔 바닥 그림자 (12-24)
			draw_texture_rect(data.texture, StageProps.picture_rect(p, size), false)
	for pot in potions:
		_draw_potion(pot.pos, pot.age, data.heal_scale_of(pot.get("tier", 0)))


## 탕약 사발: 흰 사발에 검붉은 약, 김 두 줄, 초록 빛무리. 사라지기 3초 전부터 깜빡인다.
const POTION_SCALE := 1.5
const POTION_COLOR := Color(0.45, 0.85, 0.45)


func _draw_potion(p: Vector2, age: float, tier_scale: float = 1.0) -> void:
	var sc := POTION_SCALE * tier_scale  # 등급 크기 (작은·보통·큰)
	var left := data.potion_lifetime - age
	if left < 3.0 and fmod(left, 0.4) < 0.15:
		return
	draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
	InkPaint.wash(self, Vector2(0, 30), 26.0 * sc, Color(0, 0, 0, 0.25))
	InkPaint.wash(self, Vector2.ZERO, (40.0 + sin(_t * 4.0) * 5.0) * sc, Color(0.55, 0.9, 0.5, 0.4))
	var base := Transform2D(0.0, Vector2.ONE * sc, 0.0, p + Vector2(0, sin(_t * 3.0 + p.x) * 4.0))
	draw_set_transform_matrix(base)
	var bowl := Color(0.95, 0.94, 0.88)
	Ink.blob(self, Vector2(0, 5), 19.0, Ink.INK, 2.0, 0.05, 0.62)  # 사발 몸: 붓으로 찍은 먹 테 위에 흰 덩어리
	Ink.blob(self, Vector2(0, 4), 17.0, bowl, 2.0, 0.05, 0.62)
	draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, 0.35), 0.0, Vector2(0, -2)))
	Ink.blob(self, Vector2.ZERO, 22.5, Ink.INK, 1.0, 0.04)  # 사발 입 먹 테 (고리 그림은 눌리면 너무 가늘다)
	Ink.blob(self, Vector2.ZERO, 19.5, bowl, 1.0, 0.04)
	Ink.blob(self, Vector2.ZERO, 15.0, Color(0.35, 0.12, 0.06), 4.0, 0.1)
	draw_set_transform_matrix(base)
	for k in 2:
		var x := -6.0 + k * 12.0
		var w := sin(_t * 2.0 + k) * 4.0
		Ink.stroke(self, Vector2(x, -10), Vector2(x + w, -32), 3.0, Color(1, 1, 1, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
