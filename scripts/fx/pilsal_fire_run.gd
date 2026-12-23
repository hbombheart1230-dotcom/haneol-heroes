class_name PilsalFireRun
extends Node2D
## 소다 기꺾의 까닭 (사용자 12-23 '당위성'): 화약통이 터진 자리에서 불이 바닥을 타고 소다에게 달려가, 그가 지닌 화약통까지 터뜨린다.
## 판정(시각)은 hold가, 그림은 노드가 (시뮬에서는 시각만). 자리는 PilsalPayoff.AT (마지막에 부서진 답 물체).

const AT := &"pilsal_fire_run_at"
const TONGUE := preload("res://assets/vfx/enemy/element/fire_stroke.png")
const EMBER := preload("res://assets/vfx/enemy/shimazu/fire/fire_stroke.png")
const STEPS := 9  # 길 마디
const COOL := 0.9  # 닿은 뒤 탄 자국이 식는 시간

var boss: WeakRef
var time := 0.6
var pts := PackedVector2Array()
var _t := 0.0
var _top: Node2D


## 답 물체를 다 터뜨렸다 (BossPilsalAnswer.tick): 불이 닿을 때까지 true. 이 장면이 없는 답이면 늘 false.
static func hold(e: Enemy, d: PilsalAnswerData) -> bool:
	if d == null or d.fire_run_time <= 0.0:
		return false
	var now := EnemyAttack.now_sec()
	if not e.has_meta(AT):
		e.set_meta(AT, now + d.fire_run_time)
		e.set_meta(BossPilsalAnswer.UNTIL, now + d.fire_run_time + 1.0)
		BossPilsalAnswer.hold_back(e, d.fire_run_time + 0.3)
		_begin(e, d)
		return true
	if now < float(e.get_meta(AT)):
		return true
	e.remove_meta(AT)
	_blow(e, d)
	return false


static func _begin(e: Enemy, d: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or e.get_parent() == null:
		return
	var n := PilsalFireRun.new()
	n.boss = weakref(e)
	n.time = d.fire_run_time
	n.pts = trail(e.get_meta(PilsalPayoff.AT, e.global_position + Vector2(0, 200)), e.global_position)
	n.z_as_relative = false
	n.z_index = 5  # 바닥 예고 위 (불꽃은 _top)
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO
	BigBeatCueView.dismiss(e)
	if Feedback.instance:
		Feedback.instance.play(&"riser", 0.0, 1.3)


## 닿았다: 도는 화약통(없으면 가슴)이 크게 터진다.
static func _blow(e: Enemy, d: PilsalAnswerData) -> void:
	var fuse := FuseBlast.of(e)
	var at := e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.6)
	if fuse:
		var keg := fuse.blast_at()
		at = keg if keg.distance_to(fuse.global_position) > 1.0 else at
		fuse.set_off()
	PilsalKegBlast.play_art(e.get_parent(), at, d.blast_art, d.blast_px * 1.9, 0.75, 0.9)
	if Feedback.instance:
		Feedback.instance.play(&"e_explode", 0.0, 0.8)
	GameTime.stop(e.get_tree(), 0.12, 0.05, 0.0, true, 0.0, &"pilsal_fire")


## 순수: 바닥을 타는 길 — 곧장이 아니라 도화선처럼 조금 굽는다 (난수 없음).
static func trail(from: Vector2, to: Vector2) -> PackedVector2Array:
	var side := (to - from).orthogonal().normalized()
	var out := PackedVector2Array()
	for i in STEPS + 1:
		var u := float(i) / STEPS
		out.append(from.lerp(to, u) + side * sin(u * TAU * 1.5) * 26.0 * sin(u * PI))
	return out


## 순수: 지난 t초에 불머리가 온 몫 (처음 느리고 끝에 빠르게).
static func reach(t: float, secs: float) -> float:
	var k := clampf(t / maxf(secs, 0.01), 0.0, 1.0)
	return lerpf(k, k * k, 0.45)


func _process(delta: float) -> void:
	_t += delta
	if _t >= time + COOL:
		queue_free()
		return
	queue_redraw()
	_top.queue_redraw()


func _ready() -> void:
	_top = Node2D.new()  # 불꽃은 몸 위: 졸병 사이로 달려도 보이게 (12-23 첫 영상: 바닥에만 그려 묻힘)
	_top.z_as_relative = false
	_top.z_index = 17
	_top.draw.connect(_draw_flames)
	add_child(_top)


## 바닥: 그을린 먹 + 잉걸 (닿은 뒤 식는다).
func _draw() -> void:
	var fade := 1.0 - clampf((_t - time) / COOL, 0.0, 1.0)
	for seg: PackedVector2Array in _burnt():
		InkPaint.along(self, InkPaint.STROKE, seg[0], seg[1], 74.0, Color(0.03, 0.02, 0.02, 0.8 * fade), 0.18)
		InkPaint.along(self, EMBER, seg[1], seg[0], 92.0, Color(1, 1, 1, fade), 0.15)


## 지나온 마디들 (불머리까지).
func _burnt() -> Array[PackedVector2Array]:
	var u := reach(_t, time)
	var n := pts.size() - 1
	var out: Array[PackedVector2Array] = []
	for i in n:
		var a := float(i) / n
		if a >= u:
			break
		out.append(PackedVector2Array([pts[i], pts[i].lerp(pts[i + 1], minf((u - a) * n, 1.0))]))
	return out


## 몸 위: 길 전체가 통이 터질 때까지 활활 타고, 맨 앞에서 큰 불머리가 달린다. 통이 터지면 곧 사그라든다.
func _draw_flames() -> void:
	var die := 1.0 - clampf((_t - time) / 0.25, 0.0, 1.0)
	if die <= 0.0:
		return
	var segs := _burnt()
	for i in segs.size():
		var p := segs[i][0]
		var q := segs[i][1]
		InkPaint.along(_top, TONGUE, q, p, 40.0 + 8.0 * sin(_t * 29.0 + i), Color(1, 1, 1, 0.95 * die), 0.2)
		for k in 2:  # 위로 솟는 불꽃 (붓 불길, 서로 어긋나게 일렁임)
			var lick := (92.0 if k == 0 else 66.0) * (0.75 + 0.25 * sin(_t * 23.0 + i * 1.9 + k * 2.6)) * die
			var at := p.lerp(q, 0.3 + 0.5 * k)
			InkPaint.stamp(_top, TONGUE, at + Vector2(0, -lick * 0.45), -PI * 0.5 + PI + 0.3 * sin(i * 2.3 + k + _t * 9.0), Vector2(lick * 1.3, lick * 0.62), Color(1, 1, 1, 0.9 * die))
	if _t >= time or segs.is_empty():
		return
	var last := segs[segs.size() - 1]
	var way := (last[1] - last[0]).angle()
	var beat := 1.0 + 0.12 * sin(_t * 47.0)
	var back := Vector2.from_angle(way)
	InkPaint.stamp(_top, InkPaint.STROKE, last[1] - back * 70.0, way, Vector2(300, 120) * beat, Color(0.05, 0.02, 0.01, 0.7))  # 먹 그림자: 밝은 바닥에서도 불머리가 뜨게
	InkPaint.stamp(_top, TONGUE, last[1] - back * 80.0, way + PI, Vector2(290, 118) * beat, Color.WHITE)
	InkPaint.stamp(_top, TONGUE, last[1] - back * 40.0, way + PI, Vector2(170, 64) * beat, Color(1.0, 0.98, 0.9))
