class_name PilsalFireRun
extends Node2D
## 소다 기꺾의 까닭 (사용자 12-23 '당위성'): 화약통이 터진 자리에서 불이 바닥을 타고 소다에게 달려가, 그가 지닌 화약통까지 터뜨린다.
## 판정(시각)은 hold가, 그림은 노드가 (시뮬에서는 시각만). 자리는 PilsalPayoff.AT (마지막에 부서진 답 물체).

const AT := &"pilsal_fire_run_at"
const HOT := preload("res://assets/vfx/enemy/element/fire_stroke.png")
const EMBER := preload("res://assets/vfx/enemy/shimazu/fire/fire_stroke.png")
const STEPS := 28  # 길 마디
const COOL := 0.9  # 닿은 뒤 탄 자국이 식는 시간

var boss: WeakRef
var time := 0.6
var pts := PackedVector2Array()
var _t := 0.0
var _ink: Line2D
var _fire: Line2D
var _hot: Line2D  # 획 속의 밝은 심 (잉걸 획만으로는 검은 가지처럼 보였음)


## 답 물체를 다 터뜨렸다 (BossPilsalAnswer.tick): 불이 닿을 때까지 true. 이 장면이 없는 답이면 늘 false.
static func hold(e: Enemy, d: PilsalAnswerData) -> bool:
	if d == null or d.fire_run_time <= 0.0:
		return false
	var now := EnemyAttack.now_sec()
	if not e.has_meta(AT):
		e.set_meta(AT, now + d.fire_run_time)
		e.set_meta(BossPilsalAnswer.UNTIL, now + d.fire_run_time + 1.0)
		BossPilsalAnswer.hold_back(e, d.fire_run_time + 0.3)
		PilsalSlumpIn.go(e, d, d.fire_run_time)  # 불길과 함께 영웅 쪽으로 밀려온다 (12-23)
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
	n.pts = trail(e.get_meta(PilsalPayoff.AT, e.global_position + Vector2(0, 200)), PilsalSlumpIn.dest(e))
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
	at = on_screen(at, PilsalAnswerSpots.view_rect())
	PilsalKegBlast.play_art(e.get_parent(), at, d.blast_art, d.blast_px * 1.9, 0.75, 0.9)
	if Feedback.instance and not SoundSlots.play_key(SoundSlots.BLAST, 0.9):
		Feedback.instance.play_db(&"boom_low", 4.0, 0.9)  # 예전 이름 e_explode는 묶음에 없어 소리가 안 났다
		Feedback.instance.play(&"e_gun", 0.0, 0.55)
	GameTime.stop(e.get_tree(), 0.12, 0.05, 0.0, true, 0.0, &"pilsal_fire")


## 순수: 대장이 화면 밖이어도 그의 통이 터지는 것은 보이게 화면 안으로.
static func on_screen(at: Vector2, view: Rect2) -> Vector2:
	return at.clamp(view.position, view.end) if view.has_area() else at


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
	z_index = PilsalPayoff.layer_of(boss.get_ref() as Enemy if boss else null)  # 거인이 통 앞에 서면 몸 뒤에 통째로 가려졌다 (12-23 영상). 그가 뒤면 영웅 아래
	_update()


## 도화선을 따라 달리는 불 획 하나 (12-23 '덩어리 말고 이어진 선'): 굵은 쪽이 불머리, 꼬리는 통 자리까지 가늘게 이어진다. 먹 획이 밑에 깔린다.
func _ready() -> void:
	_ink = _line(InkPaint.STROKE, 62.0, Color(0.03, 0.02, 0.02, 0.85))
	_fire = _line(EMBER, 78.0, Color(1.5, 1.25, 1.1))
	_hot = _line(HOT, 40.0, Color(1.0, 0.72, 0.34))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_hot.material = add


func _line(tex: Texture2D, w: float, col: Color) -> Line2D:
	var l := Line2D.new()
	l.texture = tex
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	l.width = w
	l.default_color = col
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(l)
	return l


## 불머리부터 통 자리까지의 점 (그림의 굵은 왼쪽 끝 = 불머리).
func _burnt() -> PackedVector2Array:
	var u := reach(_t, time) * (pts.size() - 1)
	var i := mini(int(u), pts.size() - 2)
	var out := PackedVector2Array([pts[i].lerp(pts[i + 1], u - i)])
	for k in range(i, -1, -1):
		if out[out.size() - 1].distance_to(pts[k]) > 1.0:
			out.append(pts[k])
	return out


func _update() -> void:
	var line := _burnt()
	var cool := clampf((_t - time) / COOL, 0.0, 1.0)
	for l: Line2D in [_ink, _fire, _hot]:
		l.visible = line.size() >= 2
		l.points = line
	_fire.width = 78.0 * (1.0 + 0.07 * sin(_t * 41.0)) * (1.0 - 0.6 * cool)
	_fire.modulate = Color(1.0, 1.0 - 0.45 * cool, 1.0 - 0.6 * cool, 1.0 - cool)
	_ink.modulate.a = 1.0 - cool
	_hot.width = 46.0 * (1.0 + 0.16 * sin(_t * 53.0))
	_hot.modulate.a = clampf(1.0 - cool * 3.0, 0.0, 1.0)  # 심이 먼저 식고 잉걸이 남는다
