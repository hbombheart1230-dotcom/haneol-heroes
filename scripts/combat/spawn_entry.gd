class_name SpawnEntry
extends RefCounted
## 물결 적이 나타나는 모습 (2026-12-02 사용자 안 '다'):
##   첫 무리·중간 우두머리 무리 = 먹이 번진 자리에서 원혼이 솟아오름 (WaveData.first_rise) — 솟는 rise_time초 동안
##     움직이지도 치지도 않고(물리 멈춤) 맞지도 않는다(phase_invuln). 먹 번짐 그림 한 장이 곧 자리 표시.
##   이어 나오는 잡몹 = 화면 바로 밖에서 생겨 걸어 들어옴 (WaveData.rest_walk_in) — 눈앞에 '툭' 생기지 않게.
## 값은 WaveData, 그림은 CombatFeelData.spawn_warn_art (이미 읽혀 있는 먹 번짐, 새로 읽는 것 없음).

const RISE_META := &"spawn_rising"
const WALK_IN_TRIES := 6


## 솟아오름: 바로 만들고 rise_time초 동안 눌렸다 펴지며 올라온다.
static func rise(sp: EnemySpawner, d: EnemyData, at: Vector2, elite: bool, w: WaveData) -> Enemy:
	var dd: EnemyData = sp.data_scaler.call(d) if sp.data_scaler.is_valid() else d
	var e: Enemy
	if elite:
		e = sp.spawn_elite(at, null if d == sp.elite_data else (sp.elite_scaler.call(d) if sp.elite_scaler.is_valid() else dd))
	else:
		e = sp.spawn_at(dd, at)
	if e == null:
		return null
	begin_rise(e, w.rise_time)
	var b := RiseBloom.new()
	b.life = w.rise_time + 0.5
	b.rise = w.rise_time
	if sp.waves and sp.waves.data:
		b.rim = sp.waves.data.rise_rim
	b.position = at - sp.global_position
	sp.add_child(b)
	sp.move_child(b, 0)  # 바닥 위, 적 몸 아래
	return e


## delay초 뒤에 솟아오름 (중간 우두머리 무리: 만드는 순간을 나눠 한 프레임에 몰리지 않게). 기다리는 동안 화면 최대에 센다.
static func rise_later(sp: EnemySpawner, d: EnemyData, at: Vector2, elite: bool, w: WaveData, delay: float) -> void:
	if delay <= 0.0 or not sp.is_inside_tree():
		rise(sp, d, at, elite, w)
		return
	sp._warnings += 1
	var wait := RiseDelay.new()  # 물리 틱으로 세는 기다림 (SceneTree 타이머는 판 시각을 손으로 굴리는 시뮬에서 안 돌아 물결이 안 끝났다, 12-03)
	wait.time = delay
	wait.done = func() -> void:
		sp._warnings = maxi(sp._warnings - 1, 0)
		if sp.active:
			rise(sp, d, at, elite, w)
	sp.add_child(wait)


## 적 하나를 솟게 한다 (시험·다른 길에서도). 솟는 동안 Enemy._physics_process가 tick_rise에서 멈춘다
## (트윈은 그림만 — 시뮬처럼 그림 틱 없이 물리만 돌려도 secs 뒤 풀린다).
static func begin_rise(e: Enemy, secs: float) -> void:
	if e == null or secs <= 0.0:
		return
	e.set_meta(RISE_META, secs)
	e.phase_invuln = maxf(e.phase_invuln, secs + 0.05)  # 맞지 않음
	EnemyDamage.update_mult(e)  # 받는 피해 배율을 지금 0으로 (평소엔 물리 틱이 고치는데 솟는 동안은 그 틱이 쉰다, 검토)
	var base := e.modulate  # 색(그림만)은 몸 전체, 눌림은 그림 노드만 (몸을 누르면 부딪힘 모양까지 눌린다)
	e.modulate = Color(0.2, 0.2, 0.25, 0.0)
	var tw := e.create_tween().set_parallel(true)
	tw.tween_property(e, "modulate", base, secs).set_ease(Tween.EASE_OUT)
	var art := MetaRef.valid(e.sprite) as Node2D
	if art:
		var s0 := art.scale
		art.scale = Vector2(s0.x, s0.y * 0.3)
		tw.tween_property(art, "scale", s0, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func rising(e: Enemy) -> bool:
	return e != null and e.has_meta(RISE_META)


## Enemy._physics_process 맨 앞: 솟는 중이면 남은 시간을 줄이고 true (그 틱은 움직임·공격·무적 줄이기 없음).
static func tick_rise(e: Enemy, delta: float) -> bool:
	if not e.has_meta(RISE_META):
		return false
	var left := float(e.get_meta(RISE_META)) - delta
	e.phase_invuln = maxf(e.phase_invuln - delta, 0.0)  # 무적도 솟는 시간과 같이 줄어 솟고 나면 곧 풀린다 (검토: 0.5초 더 남던 것)
	EnemyDamage.update_mult(e)
	if left <= 0.0:
		e.remove_meta(RISE_META)
		return false
	e.set_meta(RISE_META, left)
	return true


## 화면 바로 밖 자리 (영웅에게서 아무 방향). 카메라가 없으면(시뮬) walk_in_dist. 전장 안으로 줄인다.
## 원거리(OffscreenCatchup.ranged_data)는 화면 가장자리 바로 밖 (ranged_walk_in_margin, 걸어 들어오는 시간 줄이기, 12-10).
static func walk_in_point(sp: EnemySpawner, center: Vector2, w: WaveData, ws: WaveSetData, d: EnemyData = null) -> Vector2:
	var ang := sp.rng.randf_range(0.0, TAU)
	for i in WALK_IN_TRIES:  # 벽 가까이면 전장 안으로 당겨져 화면 안에 떨어질 수 있다 → 다른 방향 (검토)
		var p := SpawnPlace.safe_point(sp, edge_point(sp, center, ang + TAU * i / WALK_IN_TRIES, w, d), center, ws.spawn_min, ws.spawn_max)
		if outside(sp, center, p):
			return p
	return Vector2.INF  # 어디도 화면 밖이 아님: 부르는 쪽이 예고 뒤 등장으로


## 화면 바로 밖, ang 방향의 자리 하나 (전장 안인지·막힌 자리인지는 부르는 쪽이 본다). 카메라가 없으면 walk_in_dist.
static func edge_point(sp: EnemySpawner, center: Vector2, ang: float, w: WaveData, d: EnemyData = null) -> Vector2:
	var half := sp.view_half()
	var v := Vector2.from_angle(ang)
	var k := w.walk_in_dist
	if half.x < INF:
		var mg := OffscreenCatchup.walk_in_margin(d, w.walk_in_margin)
		var pad := OffscreenCatchup.sprite_pad(d) if mg < w.walk_in_margin else Vector2.ZERO  # 가까이 낼 때만 그림 높이만큼 더 (발 기준이라 아래 가장자리에서 몸이 보이지 않게)
		k = minf((half.x + mg + pad.x) / maxf(absf(v.x), 0.001), (half.y + mg + (pad.y if v.y > 0.0 else 0.0)) / maxf(absf(v.y), 0.001))
	return _eye(sp, center) + v * k


## p가 화면 밖인지 (카메라가 없으면 늘 그렇다).
static func outside(sp: EnemySpawner, center: Vector2, p: Vector2) -> bool:
	var half := sp.view_half()
	var off := p - _eye(sp, center)
	return half.x >= INF or absf(off.x) > half.x or absf(off.y) > half.y


## 화면 가운데: 카메라가 전장 끝에 걸리면 영웅과 다르다.
static func _eye(sp: EnemySpawner, center: Vector2) -> Vector2:
	var cam := sp.get_viewport().get_camera_2d() if sp.is_inside_tree() else null
	return CameraView.center(cam) if cam else center


## rise_later의 기다림: time초 뒤 done 한 번 (그림 없음). 생성기 아래 노드라 생성기가 사라지면 함께 사라진다.
class RiseDelay extends Node:
	var time := 0.0
	var done: Callable
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		if _t >= time:  # 이미 불렀다 (지우기는 프레임 끝이라 그 사이에 또 불려도 한 번만)
			return
		_t += delta
		if _t >= time:
			set_physics_process(false)
			if done.is_valid():
				done.call()
			queue_free()


## 솟는 자리 먹 번짐 (몸 밑, 솟는 동안 퍼졌다가 옅어짐). 그림 한 장.
class RiseBloom extends Node2D:
	var t := 0.0
	var life := 0.95
	var rise := 0.45
	var rim := Color(0, 0, 0, 0)  # 밑에 까는 밝은 테 (WaveSetData.rise_rim), 알파 0이면 안 그림
	var _spin := 0.0

	func _ready() -> void:
		_spin = VfxRng.f() * TAU

	var _pt := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > life:
			queue_free()

	func _physics_process(delta: float) -> void:  # 그리기 틱 없이 물리만 도는 시뮬에서도 풀린다 (검토)
		_pt += delta
		if _pt > life:
			queue_free()

	func _draw() -> void:
		var feel := Feedback.feel_data()
		var tex: Texture2D = feel.spawn_warn_art if feel.spawn_warn_art else feel.ring_art
		if tex == null:
			return
		var k := clampf(t / maxf(rise, 0.001), 0.0, 1.0)
		var a := 0.8 * (1.0 - clampf((t - rise) / maxf(life - rise, 0.001), 0.0, 1.0))
		var s := feel.spawn_warn_size * (0.4 + 0.6 * k)
		draw_set_transform(Vector2.ZERO, _spin + t * 0.5, Vector2(1.0, 0.5))
		if rim.a > 0.0 and feel.ring_art:  # 밝은 붓 고리를 먼저 (먹 번짐 그림은 검어서 색을 입혀도 밝아지지 않는다)
			var r := s * 1.1
			draw_texture_rect(feel.ring_art, Rect2(-r * 0.5, -r * 0.5, r, r), false, Color(rim.r, rim.g, rim.b, rim.a * a))
		draw_texture_rect(tex, Rect2(-s * 0.5, -s * 0.5, s, s), false, Color(0.06, 0.05, 0.07, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
