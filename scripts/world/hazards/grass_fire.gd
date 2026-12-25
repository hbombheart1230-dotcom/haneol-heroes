class_name GrassFire
extends Node2D
## 들불 (만주 벌판): 마른 풀 칸을 금빛 풀포기로 그려 두고, 불이 붙으면 탄 땅 위에 이어진 붓 불길이 일렁이며 이웃으로 번진다
## (번지기 1초 전: 풀이 오그라들고 칸 테에 불씨, 먹 연기 한 가닥). 그림은 FireArt — 맞는 칸과 자리가 같다 (30). 불 위의 적·영웅은 tick마다 피해. 붙이기: 번개·유성 기술이 떨어진 자리 (ElementEvents),
## 박자마다 하늘에서 떨어지는 불씨 (예고 원 → 불). 끄기: 물결 기술의 자리와 날아가는 물결 탄의 길.
## 수치·그림·소리는 FireData, 칸 상태는 FireGrid, 불씨 박자는 HazardClock (숨 고르기·강화 고르기 중엔 멈춤).

var data: FireData
var host: StageHazards
var grid: FireGrid
var clock: HazardClock
## 불씨가 떨어질 칸 (예고 중), -1 = 없음.
var ember: int = -1
## 센 것 (시험·시뮬).
var ignited: int = 0
var doused: int = 0
var enemy_ticks: int = 0
var hero_ticks: int = 0
var embers: int = 0

var _tick_t: float = 0.0
var _wet: Array[Node2D] = []
var _pace := RedrawPace.new()
var _still_key := Vector3i(1 << 30, 0, -1)
var _was_active := true
var _fire: Node2D  # 땅과 불길 한 묶음 (FireArt)
var _front: Node2D
var _warn: Node2D
var _art := FireArt.new()
var _low := FireArt.new()
var _seed := VfxRng.f()
var _front_on := false


func _init(d: FireData) -> void:
	data = d
	grid = FireGrid.new(d)
	clock = HazardClock.new(d)
	add_to_group(StepGuard.GROUP)


## 연타 전진이 타는 칸 안으로 들어가지 않게 (StepGuard).
func step_danger_at(p: Vector2, _r: float) -> bool:
	return grid.burning_at(p)


## 예고 중인 불씨 둘레 (터질 때 ember_radius 안이 붙는다): 빠질 길 막기가 내려앉을 자리로 고르지 않게 (BossMark.leaves_way).
func armed_danger_at(p: Vector2, r: float) -> bool:
	return ember >= 0 and ember < grid.at.size() and p.distance_to(grid.at[ember]) <= data.ember_radius + r


func _ready() -> void:
	_fire = Node2D.new()
	_fire.material = FireArt.material(data.cell)
	add_child(_fire)
	_warn = Node2D.new()  # 불씨 예고 고리는 불길 위에 (타는 칸에 걸쳐도 보이게)
	add_child(_warn)
	_front = Node2D.new()
	_front.material = _fire.material
	_front.z_index = 1  # 영웅 발밑 앞쪽 불길만 (낮게)
	add_child(_front)
	ElementEvents.listen(_on_element)
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	ElementEvents.unlisten(_on_element)
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func report() -> Dictionary:
	return {"fire_ignited": ignited, "fire_doused": doused, "fire_enemy_ticks": enemy_ticks, "fire_hero_ticks": hero_ticks,
		"fire_embers": embers}


func _on_node_added(n: Node) -> void:
	if n is Projectile:
		_wet.append(n)


func _on_element(element: StringName, pos: Vector2, radius: float) -> void:
	if data.ignite.has(element):
		_ignite(pos, maxf(radius, data.ignite_radius))
	elif data.douse.has(element):
		_douse(pos, maxf(radius, data.douse_radius))


func _ignite(pos: Vector2, r: float) -> void:
	var n := grid.ignite(pos, r)
	if n > 0:
		ignited += n
		_play(data.ignite_sfx)
		Feedback.vfx_burst(data.burn_vfx, pos, Vector2.UP, 1)
		queue_redraw()


func _douse(pos: Vector2, r: float) -> void:
	var n := grid.douse(pos, r)
	if n > 0:
		doused += n
		_play(data.douse_sfx)
		Feedback.vfx_burst(data.steam_vfx, pos, Vector2.UP)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if host:
		match clock.step(delta, host.running() and not host.must_hold(), host.boss()):  # 반드시 맞는 필살 칼 동안 새 불씨 미룸
			HazardClock.Event.WARN:
				ember = _pick_ember()
			HazardClock.Event.STRIKE:
				if ember >= 0:
					embers += 1
					_ignite(grid.at[ember], data.ember_radius)
				ember = -1
	var spread := grid.step(delta)
	ignited += spread.size()
	_tick_wet()
	_tick_t += delta
	if _tick_t >= data.tick:
		_tick_t -= data.tick
		_burn_units()
	# 불꽃 일렁임은 초당 20번. 떨어지는 불씨(예고)와 화면이 크게 옮겨 간 때는 바로 (붙고 꺼지는 순간은 _ignite·_douse가)
	var view_key := Vector2i((host.view_rect().position / 40.0).floor()) if host else Vector2i.ZERO
	var active := grid.burning > 0 or ember >= 0 or grid.ash_since < data.ash_fade + 0.1  # 재 자국이 옅어지는 동안도
	if active:  # 움직이는 것(불꽃·연기·불씨·옅어지는 재)이 있을 때만 초당 20번
		if _pace.due(delta, view_key, ember >= 0):
			queue_redraw()
	elif _was_active:  # 방금 멈춤 (불씨가 빈 칸에 떨어짐·불이 다 탐): 남은 예고·불꽃을 지운다 (검토)
		_still_key = Vector3i(view_key.x, view_key.y, grid.version)
		queue_redraw()
	else:  # 마른 풀·재뿐: 그림이 그대로라 칸 상태나 보이는 곳이 바뀔 때만 (2026-12-03 한가한 틀: 만주 3.4ms)
		var key := Vector3i(view_key.x, view_key.y, grid.version)
		if key != _still_key:
			_still_key = key
			queue_redraw()
	_was_active = active


func _process(delta: float) -> void:
	if grid.burning <= 0 and not _front_on and ember < 0:
		return
	_clock += delta
	(_fire.material as ShaderMaterial).set_shader_parameter("t", _clock)
	_lick_feet()


var _clock := 0.0


## 영웅이 타는 칸에 섰으면 발밑 앞쪽에 낮은 불길 한 줄 (발목까지: 몸은 안 가린다).
func _lick_feet() -> void:
	var p := host.player if host else null
	var on := p != null and is_instance_valid(p) and not p.is_dead() and grid.burning_at(p.global_position)
	if not on and not _front_on:
		return
	_front_on = on
	RenderingServer.canvas_item_clear(_front.get_canvas_item())
	if on:
		var f := front_row(p.global_position)
		_low.flame(f[0], f[1], FRONT_TALL, 1.0, FireArt.LEFT | FireArt.RIGHT, _seed)
		_low.flush(_front)


## 발 자리 앞 불길 [밑동 가운데, 너비]: 타는 칸 밖으로 나가지 않는다 (순수, 시험용).
func front_row(foot: Vector2) -> Array:
	var c := data.cell
	var left := foot.x - FRONT_WIDE * 0.5
	var right := foot.x + FRONT_WIDE * 0.5
	if not grid.burning_at(Vector2(left, foot.y)):
		left = floorf(foot.x / c) * c
	if not grid.burning_at(Vector2(right, foot.y)):
		right = floorf(foot.x / c) * c + c
	var y := foot.y + 12.0
	if not grid.burning_at(Vector2(foot.x, y)):
		y = floorf(foot.y / c) * c + c - 2.0
	return [Vector2((left + right) * 0.5, y), right - left]


func _pick_ember() -> int:
	var pts := PackedVector2Array()
	for e in host.enemies():
		if e is Node2D and is_instance_valid(e):
			pts.append((e as Node2D).global_position)
	var hero := host.player.global_position if host.player else Vector2.ZERO
	return grid.pick_ember(host.view_rect(), hero, pts, data.ember_radius)


## 물결 탄이 지나가는 길의 불을 끈다.
func _tick_wet() -> void:
	for j in range(_wet.size() - 1, -1, -1):
		var p := _wet[j]
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not p.is_inside_tree():
			_wet.remove_at(j)
			continue
		if data.douse.has(p.get_meta(&"element", &"")):
			var i := grid.cell_at(p.global_position)
			if i >= 0 and grid.state[i] != FireGrid.State.ASH:
				_douse(p.global_position, data.douse_radius * (p as Projectile).size_scale)


func _burn_units() -> void:
	if host == null:
		return
	for e in host.enemies():
		var en := e as Enemy
		if en and is_instance_valid(en) and en.health and en.health.is_alive() and grid.burning_at(en.global_position):
			enemy_ticks += 1
			en.health.damage(data.enemy_damage)
	var p := host.player
	if p and is_instance_valid(p) and not p.is_dead() and not p.is_invulnerable() and grid.burning_at(p.global_position):
		hero_ticks += 1
		if hero_ticks % 2 == 1:  # 불길은 0.5초마다 한 번씩 데므로 1초에 한 번만 센다 (화살 한 대와 견주려고)
			p.hit_log.note(&"fire")
		PlayerHurt.light(p, data.hero_damage, &"fire")  # 작은 화상: 피격 무적·밀쳐내기 없이 알림만 (16.1) (불 속에 서서 무적이 되지 않게)


func _play(kind: StringName) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, 0.08)


const FRONT_WIDE := 92.0
const FRONT_TALL := 27.0
const ROWS := [0.48, 0.95]  ## 칸 안 불길 두 줄의 밑동 (칸 높이의 몫)
const ROW_TALL := [0.68, 1.0]  ## 뒷줄은 낮게: 탄 땅과 그 위의 적이 보이게
## 마른 풀잎을 모아 한 번에 그린다 (모양·색은 Ink.stroke 그대로).
var _batch := InkBatch.new()
## 마른 풀 바탕은 먹 번짐 그림 한 장으로 모아 그린다 (단색 다각형 덩어리 대신: 사용자 20.16 '전장 효과 얼룩', 12-20).
var _wash := InkBatch.new()
## 먹 번짐 그림은 가장자리가 옅게 빠져서, 예전 덩어리와 같은 크기로 보이게 반지름에 곱한다.
const WASH_K := 1.3
## 지난 그리기에서 재 자국을 그린 칸 수 (시험: 옅어진 뒤 0).
var ash_drawn := 0


func _draw() -> void:
	var view := host.view_rect().grow(data.cell + 40.0) if host else Rect2(-1e6, -1e6, 2e6, 2e6)
	var c := data.cell
	if _jit.size() != grid.size():
		_cache_cells(c)
	ash_drawn = 0
	var hot := PackedInt32Array()
	var next := PackedInt32Array()
	for i in grid.size():
		if not view.has_point(grid.at[i]):
			continue
		match grid.state[i]:
			FireGrid.State.DRY:
				var p := grid.at[i] + _jit[i]  # 마른 풀만 조금씩 비틀어 줄 맞춘 격자로 안 보이게 (미리 계산해 둔 값)
				var burnt := maxf(grid.smoke_part(i), 0.0) if grid.burning > 0 else 0.0
				_stain(p, c * 0.62, Color(data.dry_color, 0.16), 0.6)
				if grid.burning > 0 and grid.smoking(i):
					next.append(i)
					_art.ground(FireArt.Kind.CATCH, grid.at[i], c, burnt, grid.open_sides(i), i * 0.37)
				_draw_dry(p, c, i, burnt)
			FireGrid.State.BURNING:
				hot.append(i)
				_art.ground(FireArt.Kind.SCORCH, grid.at[i], c, clampf(0.6 + grid.age[i] * 2.0, 0.0, 1.0), grid.open_sides(i), 0.0)
			FireGrid.State.ASH:
				var k := ash_alpha(grid.age[i], data.ash_fade)
				if k > 0.0:
					ash_drawn += 1
					_art.ground(FireArt.Kind.ASH, grid.at[i], c, k, grid.open_sides(i), 0.0)
	_raise(hot, next, c)
	_wash.flush(self, InkPaint.WASH)  # 바탕 먼저 (그림 한 장, 그리기 1회)
	_batch.flush(self)
	if _warn:
		RenderingServer.canvas_item_clear(_warn.get_canvas_item())
		if ember >= 0:
			_draw_ember(_warn, grid.at[ember])
	if _fire:
		RenderingServer.canvas_item_clear(_fire.get_canvas_item())
		_art.flush(_fire)
	else:
		_art.clear()


## 불길과 연기는 땅 다음에, 위 줄부터 (앞 불길이 뒤 불길을 덮게).
func _raise(hot: PackedInt32Array, next: PackedInt32Array, c: float) -> void:
	var rows: Array = []
	for i in hot:
		var left := data.burn_time - grid.age[i]
		var on := clampf(0.6 + grid.age[i] * 2.0, 0.0, 1.0) * lerpf(0.55, 1.0, clampf(left / 0.8, 0.0, 1.0))  # 데는 동안은 끝까지 불이 보인다
		var ends := grid.open_sides(i) & (FireArt.LEFT | FireArt.RIGHT)
		for k in ROWS.size():
			var base := grid.at[i] + Vector2(0.0, c * (float(ROWS[k]) - 0.5))
			rows.append([base, on * float(ROW_TALL[k]), ends, _seed + base.y * 0.0137])  # 씨앗은 줄마다: 옆 칸과는 이어지고 위아래 줄과는 다르다
	rows.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	for r: Array in rows:
		_art.flame(r[0], c, FireArt.TALL, r[1], r[2], r[3])
	for i in next:
		_art.wisp(grid.at[i] + _jit[i] * 0.5 + Vector2(0.0, c * 0.12), grid.smoke_part(i), i * 0.37)
	if ember >= 0:  # 떨어지는 불씨: 꼬리를 끄는 불덩이
		var drop := grid.at[ember] + Vector2(0, -520.0 * (1.0 - clock.warn_ratio()))
		_art.flame(drop + Vector2(0, 14.0), 40.0, 96.0, 1.0, FireArt.LEFT | FireArt.RIGHT | FireArt.FULL, _seed)


## 칸 바탕 한 자리: 납작한 먹 번짐 (가운데 p, 반지름 r, 세로 squash).
func _stain(p: Vector2, r: float, col: Color, squash: float) -> void:
	var h := Vector2(r, r * squash) * WASH_K
	_wash.stamp(Transform2D.IDENTITY, Rect2(p - h, h * 2.0), col)


## 재 자국 진하기: 재가 된 뒤 fade초 동안 1 → 0 (끝은 부드럽게). 0이면 그리지 않는다.
static func ash_alpha(age: float, fade: float) -> float:
	if fade <= 0.0:
		return 0.0
	var k := clampf(1.0 - age / fade, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## 칸 번호로 정해지는 작은 비틀기 (판마다 같다).
static func _jitter(i: int, amount: float) -> Vector2:
	return Vector2(sin(i * 12.9898) * 43758.5453, sin(i * 78.233) * 12543.123).posmod(1.0) * 2.0 * amount - Vector2.ONE * amount


## burnt = 곧 붙을 칸이 그을린 정도: 풀이 짙어지며 오그라든다.
func _draw_dry(p: Vector2, _c: float, i: int, burnt: float = 0.0) -> void:
	var col := data.dry_color.lerp(Color(0.2, 0.11, 0.05, 0.95), burnt)
	if data.dry_embers:  # 갑판: 짧은 재 부스러기 둘 (풀잎 넷보다 싸다), 두 칸에 하나는 불씨 한 점
		for k in 2:
			var flake := p + _dry_base[i * 4 + k * 2]
			_batch.stroke(flake, flake + Vector2(9.0 - k * 16.0, 3.0), 4.0, col)
		if i % 2 == 0:
			var spark := p + _dry_base[i * 4 + 1]
			_batch.stroke(spark, spark + Vector2(1.0, -7.0), 5.0, data.ember_color)
		return
	for k in 4:
		var base := p + _dry_base[i * 4 + k]
		_batch.stroke(base, base + _dry_tip[i * 4 + k].rotated((k - 1.5) * 0.7 * burnt) * (1.0 - 0.45 * burnt), 6.0, col)


## 칸 번호로만 정해지는 비틀기·마른 풀잎 자리 (그릴 때마다 sin/cos를 다시 하던 것, 값 그대로).
var _jit := PackedVector2Array()
var _dry_base := PackedVector2Array()
var _dry_tip := PackedVector2Array()


func _cache_cells(c: float) -> void:
	var n := grid.size()
	_jit.resize(n)
	_dry_base.resize(n * 4)
	_dry_tip.resize(n * 4)
	for i in n:
		_jit[i] = _jitter(i, c * 0.22)
		for k in 4:
			_dry_base[i * 4 + k] = Vector2((k - 1.5) * c * 0.24 + sin(i * 2.1 + k) * 8.0, cos(i * 1.3 + k) * c * 0.22)
			_dry_tip[i * 4 + k] = Vector2(-8.0 + k * 5.0, -c * (0.34 + 0.08 * sin(i + k)))


## 불씨 예고: 떨어질 자리에 줄어드는 고리.
func _draw_ember(on: CanvasItem, p: Vector2) -> void:
	var t := clock.warn_ratio()
	var r := data.ember_radius * (1.25 - 0.25 * t)
	var st := InkUiStyle.default()  # 반지름 r은 그대로: 붓 고리의 바깥이 r, 안쪽은 먹 번짐
	InkPaint.wash(on, p, r, Color(data.ember_color, (0.08 + 0.12 * t) * st.wash_alpha_mult))
	InkPaint.ring(on, p, r, Color(data.ember_color, (0.45 + 0.5 * t) * st.ring_alpha_mult))
	# 떨어지는 불덩이는 _raise가 불길과 한 묶음으로
