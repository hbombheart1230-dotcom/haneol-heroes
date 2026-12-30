class_name GrassFire
extends Node2D
## 들불 (만주 벌판): 마른 풀 칸을 금빛 풀포기로 그려 두고, 불이 붙으면 탄 땅 위에 붓 불길이 가장자리를 태우며 이웃으로 번진다
## (번지기 1초 전: 풀이 오그라들고 칸 테에 불씨, 먹 연기 한 가닥). 불·재·연기의 그림은 FireView (30). 불 위의 적·영웅은 tick마다 피해. 붙이기: 번개·유성 기술이 떨어진 자리 (ElementEvents),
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
var _look_t: float = 0.0
var _wet: Array[Node2D] = []
var _pace := RedrawPace.new()
var _still_key := Vector3i(1 << 30, 0, -1)
var _was_active := true
## 판이 멈춘 채 카메라만 옮겨 갈 때 (광폭 멈춤) 더 그려 둘 곳. 판이 다시 흐르면 비운다.
var _ahead := Rect2()
## 불·재·연기·불씨 그림 (마른 풀만 여기서 그린다).
var view: FireView
## 지난 그리기에서 재 자국을 그린 칸 수 (시험: 옅어진 뒤 0).
var ash_drawn: int:
	get:
		return view.ash_drawn if view else 0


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
	view = FireView.new(self)
	add_child(view)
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


## 곧 판이 멈춘 채 화면이 to로 옮겨 간다 (FrenzyFreeze): 멈춘 동안은 다시 그리지 않으니 가는 길까지 지금 한 번 그려 둔다 (옛 화면 끝에서 불자리가 곧게 잘려 보였다, 39).
func draw_ahead(to: Rect2) -> void:
	_ahead = to
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _ahead.has_area():
		_ahead = Rect2()
		queue_redraw()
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
	_rest(delta)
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


## 예고가 덮은 칸은 불이 작아지고, 그동안과 다시 자라는 동안 영웅은 데지 않는다 (적은 그대로 덴다).
func _rest(delta: float) -> void:
	if host == null:
		return
	if grid.burning <= 0:
		if _look_t > 0.0:  # 불이 다 꺼졌다: 남은 표를 지워 다음 불에 묻어나지 않게
			_look_t = 0.0
			view.hush.fill(0)
			grid.calm.fill(0.0)
		return
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = FireView.LOOK
		view.look(_seen())
	grid.rest(view.hush, delta)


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
	if p and is_instance_valid(p) and not p.is_dead() and not p.is_invulnerable() and grid.burns_hero(p.global_position):
		hero_ticks += 1
		if hero_ticks % 2 == 1:  # 불길은 0.5초마다 한 번씩 데므로 1초에 한 번만 센다 (화살 한 대와 견주려고)
			p.hit_log.note(&"fire")
		PlayerHurt.light(p, data.hero_damage, &"fire")  # 작은 화상: 피격 무적·밀쳐내기 없이 알림만 (16.1) (불 속에 서서 무적이 되지 않게)


func _play(kind: StringName) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, 0.08)


## 마른 풀잎을 모아 한 번에 그린다 (모양·색은 Ink.stroke 그대로).
var _batch := InkBatch.new()
## 마른 풀 바탕은 먹 번짐 그림 한 장으로 모아 그린다 (단색 다각형 덩어리 대신: 사용자 20.16 '전장 효과 얼룩', 12-20).
var _wash := InkBatch.new()
## 테 없는 번짐(InkSoftBlot)은 끝이 넓게 옅어져서, 예전 덩어리와 같은 크기로 보이게 반지름에 곱한다.
const WASH_K := 1.9


## 그리고 살피는 곳: 화면과 그 둘레 한 칸 남짓.
func _seen() -> Rect2:
	if host == null:
		return Rect2(-1e6, -1e6, 2e6, 2e6)
	var now := host.view_rect()
	return (now.merge(_ahead) if _ahead.has_area() else now).grow(data.cell + 40.0)


func _draw() -> void:
	var seen := _seen()
	var c := data.cell
	if _jit.size() != grid.size():
		_cache_cells(c)
	var wide := seen.grow(c)  # 바탕 얼룩은 한 칸 넘게 퍼진다: 화면 끝에서 툭 나타나지 않게
	for i in grid.size():
		if grid.unburnt(i) and wide.has_point(grid.at[i]):
			var p := grid.at[i] + _jit[i]  # 칸마다 조금씩 비틀어 줄 맞춘 격자로 안 보이게 (미리 계산해 둔 값)
			var odd := _jitter(i + 991, 1.0)  # 바탕 얼룩은 크기와 자리를 더 흩는다: 같은 타원이 줄 서 보이지 않게 (33)
			_stain(p + odd * c * 0.3, c * (0.68 + 0.3 * odd.x), Color(data.dry_color, 0.2 + 0.05 * odd.y), 0.55 + 0.2 * odd.y, odd.x * PI)
			if seen.has_point(grid.at[i]):
				_draw_dry(p, c, i, maxf(grid.smoke_part(i), 0.0) if grid.burning > 0 else 0.0)
	_wash.flush(self, InkSoftBlot.tex())  # 바탕 먼저 (그림 한 장, 그리기 1회)
	_batch.flush(self)
	if view:
		view.show_fire(seen)


## 칸 바탕 한 자리: 납작한 먹 번짐 (가운데 p, 반지름 r, 세로 squash). 얼룩은 칸마다 turn만큼 돌려 같은 무늬가 줄 서지 않게.
func _stain(p: Vector2, r: float, col: Color, squash: float, turn: float) -> void:
	var h := Vector2.ONE * r * WASH_K
	_wash.stamp(Transform2D(0.0, Vector2(1.0, squash), 0.0, p) * Transform2D(turn, Vector2.ZERO), Rect2(-h, h * 2.0), col)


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
