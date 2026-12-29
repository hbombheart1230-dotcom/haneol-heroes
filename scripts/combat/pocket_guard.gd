class_name PocketGuard
extends RefCounted
## 주머니 지킴 (2026-12-04 한산 짐 상자 너머 총수, 사용자 폰 14.1 물결 2): 생성기마다 하나 (EnemySpawner.pockets).
## 영웅이 못 닿는 주머니(ReachField)에 적이 나오지 않게 옮기고, 주머니·화면 밖에서는 쏘지 못하게 한다.
## 갇힘 풀기(EnemyUnstick)는 '다가가려는데 못 감'만 세서, 제자리에서 쏘는 사수·대형은 주머니에 남았다.
## 주머니가 아니어도 영웅까지 막는 원에 가린 자리에서는 쏘지 않는다 (clear_line).
## 막는 원(Obstacles.version)이나 걸을 곳(walk_area, 구역 넘기)이 바뀌면 다시 만든다. 난수를 쓰지 않는다.

var spawner: EnemySpawner
## 막는 원 (StageApply가 넣는다). 없으면 주머니 검사 없음. 원을 다시 지으면(구역 넘기·엄폐 기둥 섬·깨짐) 칸 지도를 미리 만든다.
var obstacles: Obstacles:
	set(v):
		if obstacles and is_instance_valid(obstacles) and obstacles.rebuilt.is_connected(prepare_soon):
			obstacles.rebuilt.disconnect(prepare_soon)
		obstacles = v
		if v:
			v.rebuilt.connect(prepare_soon)
		prepare_soon()
var _field: ReachField
var _version: int = -1
var _area := PackedVector2Array()
## 걸을 곳 새로 넣은 차례 (EnemySpawner.walk_area_version): 배열을 견주지 않고 수만 (적마다 매 틱 불림, pocket-trim).
var _area_version: int = -1
## 일꾼 스레드에서 만드는 칸 지도 (ReachField.build: 한 장 PC 디버그 55~70ms, S20 출시 120~200ms — 구역을 넘은 뒤
## 첫 등장 틀에 만들면 그만큼 끊겼다, 끊김 12-04). 막는 원·걸을 곳이 바뀐 틀 끝에 시작해 가림(~1초) 동안 끝난다.
var _task: int = -1
var _task_key: Array = []
## 일꾼이 결과를 넣는 칸 [ReachField] (자기 자신을 붙잡지 않게 따로: 일꾼 쪽에서 이 물건이 지워지는 일이 없게, 검토 ea948504).
var _box: Array = []
var _soon: bool = false


func _init(sp: EnemySpawner) -> void:
	spawner = sp


## 지금 막는 원·걸을 곳의 칸 지도 (없으면 null).
func field() -> ReachField:
	if obstacles == null or not is_instance_valid(obstacles) or spawner == null:
		return null
	if _field == null or _version != obstacles.version or _area_version != spawner.walk_area_version:  # 수만 견줌 (적마다 매 틱 불림)
		if _try_edit():
			return _field
		var key := [obstacles.version, spawner.walk_area_version]
		var ready := _task >= 0 and _task_key == key
		_finish_task()
		_version = obstacles.version
		_area = spawner.walk_area.duplicate()
		_area_version = spawner.walk_area_version
		var got: ReachField = _box[0] if ready and not _box.is_empty() else null
		_field = got if got else ReachField.build(obstacles.circles, _area, spawner.arena_rect, Enemy.ai_data().pocket_hero_r)
		_box = []
	return _field


## 이 틀 끝에 칸 지도 만들기를 건다 (같은 틀에 원·걸을 곳이 여러 번 바뀌어도 한 번).
func prepare_soon() -> void:
	if not _soon:
		_soon = true
		prepare.call_deferred()


## 지금 막는 원·걸을 곳의 칸 지도를 일꾼 스레드에서 만들기 시작한다 (이미 맞으면 아무것도 안 함). 결과는 field()가 받는다.
func prepare() -> void:
	_soon = false
	if obstacles == null or not is_instance_valid(obstacles) or spawner == null:
		return
	var key := [obstacles.version, spawner.walk_area_version]
	if (_field != null and _version == key[0] and _area_version == key[1]) or (_task >= 0 and _task_key == key):
		return
	if _try_edit():
		return
	_finish_task()
	_task_key = key
	_box = [null]
	_task = WorkerThreadPool.add_task(PocketGuard._build_into.bind(_box, obstacles.circles.duplicate(), spawner.walk_area.duplicate(),
		spawner.arena_rect, Enemy.ai_data().pocket_hero_r))


## 일꾼 스레드에서: 칸 지도를 만들어 box[0]에 (자료는 모두 복사본, 씬 나무·물리 서버를 건드리지 않는다).
static func _build_into(box: Array, circles: PackedVector3Array, area: PackedVector2Array, rect: Rect2, hero_r: float) -> void:
	box[0] = ReachField.build(circles, area, rect, hero_r)


## 걸을 곳은 그대로이고 막는 원만 빠졌으면(엄폐 기둥 깨짐) 지도를 그 둘레만 고친다 (ReachFieldEdit, 다시 만든 것과 같은 답). 고쳤으면 true.
func _try_edit() -> bool:
	if _field == null or _area_version != spawner.walk_area_version:
		return false
	var now := obstacles.circles
	var old := _field._circles
	if now.size() >= old.size():
		return false
	var removed := PackedVector3Array()
	var j := 0
	for x in old:
		if j < now.size() and now[j].is_equal_approx(x):
			j += 1
		else:
			removed.append(x)
	if j != now.size():
		return false
	var g := _field
	for c in removed:
		g = ReachFieldEdit.without(g, c)
		if g == null:
			return false
	_field = g
	_version = obstacles.version
	return true


## 돌던 만들기를 끝까지 기다린다 (결과는 _box에 남는다).
func _finish_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:  # 지워지기 전 (여기서는 자기 함수를 부를 수 없다)
		WorkerThreadPool.wait_for_task_completion(_task)


func in_pocket(p: Vector2) -> bool:
	var f := field()
	return f != null and f.in_pocket(p)


## 주머니면 가장 가까운 영웅이 다니는 곳으로 (아니면 그대로).
func out(p: Vector2) -> Vector2:
	var f := field()
	return f.out_of_pocket(p) if f else p


## 여기서 쏴도 되는지: 주머니가 아니고, 영웅까지 막는 원에 가리지 않고, 화면 안 (보이는 가장자리 밖 shot_screen_margin px까지, 음수 = 화면 검사 끔).
func can_shoot(p: Vector2) -> bool:
	if in_pocket(p):
		return false
	var hero := MetaRef.valid(spawner.target if spawner else null) as Node2D
	if hero and not clear_line(p, hero.global_position):
		return false
	return on_view(p)


## 보이는 화면 안 (가장자리 밖 shot_screen_margin px까지, 음수 = 끔).
## inset > 0이면 가장자리에서 그만큼 안쪽까지만.
func on_view(p: Vector2, inset: float = 0.0) -> bool:
	var margin := Enemy.ai_data().shot_screen_margin
	if margin < 0.0 or spawner == null or not spawner.is_inside_tree():
		return true
	var half := spawner.view_half()
	var cam := spawner.get_viewport().get_camera_2d()
	if half == Vector2.INF or cam == null:
		return true
	if inset > 0.0:
		margin = -inset
	var d := p - CameraView.center(cam)  # 흔들림 뺀 화면 (판정)
	return absf(d.x) <= half.x + margin and absf(d.y) <= half.y + margin


## EnemyAttack.shot_gate (EnemySetup이 bind로 건다): 우두머리·중간 우두머리의 사격은 따로 (BossStaging이 화면 안을 맞춘다).
static func shot_ok(p: Vector2, e: Enemy) -> bool:
	if not is_instance_valid(e) or e.attack == null:
		return true
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return true
	if not e.attack.is_shoot():
		return free_offscreen(e) or sp.pockets.on_view(p, Enemy.ai_data().rush_screen_inset if rushes(e) else 0.0)
	if CritterSwat.is_boss_tier(e):
		return true
	return sp.pockets.can_shoot(p) and (e.attack.is_chaining() or not body_in_view(e) or _in(feet_rect(e), p))

## 쏘는 졸병: 발이 화면 안이고 몸 가운데가 가장자리에서 몸 반지름 안쪽에 든 뒤에만 준비를 시작한다 (12-29 "왜 맞는지 모르게 맞는다":
## 예전엔 가장자리 24px 밖에서도 시작했다). 시작한 뒤 화면 밖이 된 것은 그대로 쏘고, 이어 쏘는 다음 발도 예전 여유대로.
## 대형은 절반 넘게 화면 안이어야 겨누기 시작하고 (FormationWalkIn.wants), 그때도 화면 밖 사람은 그 일제에서 빠진다 (예전 24px 밖과 같이). 정예·중장·대장과 화면 밖 동작이 의도된 적은 예전 그대로.
static func body_in_view(e: Enemy) -> bool:
	return e.data != null and e.attack != null and not e.data.is_boss and not e.data.is_elite and e.data.boss_feel == null \
			and not e.data.offscreen_exempt and Enemy.ai_data().shot_body_inset >= 0.0 and e.attack.is_shoot() and e.is_inside_tree()


## 이 졸병의 발이 서면 몸이 화면 안인 네모 (CameraView.rect: 세로 폰·폴드 안쪽 모두 지금 보이는 크기). 카메라가 없으면 빈 Rect2.
## 지도 끝에 닿은 쪽은 벽 안쪽 여백만 (rush_screen_inset): 벽에 붙은 졸병도 쏠 수 있게.
static func feet_rect(e: Enemy) -> Rect2:
	var r := CameraView.rect(e.get_viewport())
	if not r.has_area():
		return Rect2()
	var ai := Enemy.ai_data()
	var half := e.body_radius * e.size_mult * ai.shot_body_inset if e.formation == null else 0.0  # 대형 구성원은 제 줄에 서니 몸 가운데만 화면 안이면 된다 (가장자리 30px 안에 선 줄이 통째로 못 쏘지 않게, 재검토)
	var wall := minf(half, ai.rush_screen_inset)
	var mid := e.data.sprite_offset * EnemySprite.look(e)  # 발 → 몸 가운데
	var cam := e.get_viewport().get_camera_2d()
	var left := wall if r.position.x <= cam.limit_left + 1.0 else maxf(half - mid.x, 0.0)
	var right := wall if r.end.x >= cam.limit_right - 1.0 else maxf(half + mid.x, 0.0)
	var top := wall if r.position.y <= cam.limit_top + 1.0 else maxf(half - mid.y, 0.0)
	return r.grow_individual(-left, -top, -right, -maxf(half + mid.y, 0.0))


static func _in(r: Rect2, p: Vector2) -> bool:
	return not r.has_area() or (p.x >= r.position.x and p.x <= r.end.x and p.y >= r.position.y and p.y <= r.end.y)


## 화면 밖이라 걸어 들어와야 하는 쏘는 졸병인가. 솟는 중·숨은 매복·휩쓸기 중 등 제 길이 있는 적은 뺀다.
static func must_come(e: Enemy) -> bool:
	return e.formation == null and body_in_view(e) and not _in(feet_rect(e), e.global_position) and OffscreenCatchup.eligible(e)


## 걸어 들어온 쏘는 졸병이 설 수 있는 가장 먼 거리 (EnemySteer.chase, 37): 몸이 화면 안이면 사거리 바로 안. 0 = 제 preferred_range대로.
static func far_stand(e: Enemy) -> float:
	var short: float = Enemy.ai_data().shot_far_stand[clampi(e.difficulty_mode, 0, 2)]
	if short < 0.0 or e.formation != null or not body_in_view(e) or not _in(feet_rect(e), e.global_position):
		return 0.0
	return e.attack.data.trigger_range - short


## 쏘는 졸병이 이번 틱 걸을 방향 (EnemySteer.chase): 밖이면 서지 않고 가장 가까운 화면 안 자리로 (걸을 수 없는 자리면 영웅 쪽으로).
## extra만큼 더 안쪽까지 들어오면 dir 그대로, 다만 물러나는 걸음이 화면 밖으로 이어지면 선다 (들어왔다 나갔다 떨지 않게).
static func way_in(e: Enemy, dir: Vector2) -> Vector2:
	if e.formation != null or not body_in_view(e) or not OffscreenCatchup.eligible(e):
		return dir
	var r := feet_rect(e)
	if not r.has_area():
		return dir
	var at := e.global_position
	var hero := e.target.global_position
	var extra := Enemy.ai_data().shot_walk_in_extra
	if _in(r.grow(-extra), at):
		return Vector2.ZERO if dir.dot(hero - at) < 0.0 and not _in(r, at + dir.normalized() * extra * 2.0) else dir
	if _in(r, at) and dir.dot(hero - at) > 0.0:
		return dir  # 문턱을 막 넘었고 제 걸음도 안쪽이다
	var goal := at.clamp(r.position + Vector2(extra, extra), r.end - Vector2(extra, extra))
	var sp := e.get_parent() as EnemySpawner
	if sp:
		goal = sp.pockets.out(sp.bounded(goal))
	return at.direction_to(goal if _in(r, goal) else hero)


## 적장(중장·정예)·기마의 돌진·찌르기인가: 멀리서 한 번에 닿으므로 몸이 보인 뒤에 시작한다.
static func rushes(e: Enemy) -> bool:
	return e.attack.data.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST] \
			and (CommanderMoves.tier_of(e) != CommanderMoves.Tier.NONE or MountStride.is_mount(e))


## 화면 밖에서도 시작해도 되는 근접 (12-25: 정예의 '피한 자리 이어치기'가 743px 밖에서 영웅 자리를 치던 구멍): 우두머리 (BossStaging이 본다) ·
## 다치지 않는 몸짓·부르기 · 뛰어내림 (영웅 곁에 그림자가 보인다) · 화면 밖 동작이 의도된 적.
static func free_offscreen(e: Enemy) -> bool:
	var d := e.attack.data
	return e.data == null or e.data.is_boss or e.data.offscreen_exempt or d.damage <= 0 or d.leap or d.land_behind \
		or (d.marks != null and d.radius <= 0.0)  # 제 몸은 안 치고 바닥 표시만 까는 수 (꽂힌 칼 터짐 등): 표시가 보인다


## a→b 선이 막는 원(반지름 × shot_cover_frac 안)을 지나지 않는지. 원이 없으면 true.
## 한산 짐 상자 너머 총수: 영웅은 비집고 들어갈 수 있는 컵이라 '못 닿는 곳'은 아니었고, 화살이 궤짝 위로 지나갔다.
func clear_line(a: Vector2, b: Vector2) -> bool:
	if obstacles == null or not is_instance_valid(obstacles):
		return true
	var k := Enemy.ai_data().shot_cover_frac
	var lo := a.min(b)
	var hi := a.max(b)
	for c in obstacles.circles:
		var r := c.z * k
		if c.x + r < lo.x or c.x - r > hi.x or c.y + r < lo.y or c.y - r > hi.y:  # 선분을 싼 네모에서 r 넘게 떨어지면 닿을 수 없다 (같은 답, 사수마다 매 틱이라)
			continue
		var o := Vector2(c.x, c.y)
		if Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < r:
			return false
	return true

