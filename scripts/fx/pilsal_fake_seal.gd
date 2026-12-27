class_name PilsalFakeSeal
extends Node2D
## 모용희 지옥 (33, 메인 12-28): 둘째 도장과 함께 솟는 가짜. 처음부터 금이 가 있고 글자의 빛이 죽어 있다 — 표시도, 남은 수도 없다.
## 그림일 뿐이라 평타가 그쪽으로 끌리지 않는다. 영웅이 곁에 잠깐 서면 혼자 바스러진다 (여기가 아니라는 것을 바로 알게).

const META := &"pilsal_fake_seal"
const RISE := 0.18
const STAY := 0.35  ## 곁에 이만큼(초) 서면 바스러진다
const GONE := 0.3
const DULL := Color(0.62, 0.66, 0.72)
const INK := Color(0.03, 0.05, 0.08)
const TURNS: Array[float] = [70.0, -70.0, 100.0, -100.0, 130.0, -130.0, 45.0, -45.0]
## 금 넷 (몸 폭·키의 몫: 시작 → 끝): 어깨에서 밑동까지 가로지른다.
const CRACKS: Array[Vector4] = [Vector4(-0.42, 0.98, 0.08, 0.5), Vector4(0.08, 0.5, 0.4, 0.08), Vector4(0.08, 0.5, -0.36, 0.24), Vector4(0.4, 0.9, 0.08, 0.5)]

var target: WeakRef
var near := 115.0
var body := 22.0
var _t := 0.0
var _by := 0.0
var _end := -1.0
var _ink := StrokeBatch.new()


## 순수: 가짜가 설 자리 — 대장 둘레로 돌아간 곳 가운데 영웅에게서 진짜보다 farther 넘게 먼 첫 자리. 없으면 INF (안 세운다).
static func spot(boss: Vector2, real: Vector2, hero: Vector2, farther: float, ok: Callable) -> Vector2:
	for deg in TURNS:
		var at := boss + (real - boss).rotated(deg_to_rad(deg))
		if at.distance_to(hero) >= real.distance_to(hero) + farther and ok.call(at):
			return at
	return Vector2.INF


static func beside(e: Enemy, real: Enemy, p: Player, d: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or e.get_parent() == null:  # 그림 없는 판
		return
	clear(e)
	var s := PilsalPushPlan.space_of(e, p)
	var view := AnswerView.reach()
	var at := spot(e.global_position, real.global_position, p.global_position, d.fake_farther, func(q: Vector2) -> bool:
		return WalkArea.contains(s.area, q) and not s.bumps(e.global_position, q) and not s.hidden(q) and (not view.has_area() or view.has_point(q)))
	if not at.is_finite():
		return
	var n := PilsalFakeSeal.new()
	n.target = weakref(p)
	n.near = d.near_px
	n.body = real.body_radius * EnemySprite.look(real)
	n.z_as_relative = false
	n.z_index = d.target_z
	e.get_parent().add_child(n)
	n.global_position = at
	e.set_meta(META, n)


static func clear(e: Enemy) -> void:
	var n := MetaRef.live(e, META) as PilsalFakeSeal
	if n:
		n.crumble()
	e.remove_meta(META)


func crumble() -> void:
	if _end < 0.0:
		_end = _t


func _process(delta: float) -> void:
	_t += delta
	var p := target.get_ref() as Player if target else null
	_by = _by + delta if p and p.global_position.distance_to(global_position) <= near else 0.0
	if _by >= STAY and _end < 0.0:
		crumble()
		if Feedback.instance:
			Feedback.instance.play(&"mat_blunt", 0.0, 1.5)
	if _end >= 0.0 and _t - _end > GONE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var up := clampf(_t / RISE, 0.0, 1.0)
	var out := clampf((_t - _end) / GONE, 0.0, 1.0) if _end >= 0.0 else 0.0
	draw_set_transform(Vector2(0, 26.0 * (1.0 - up) + 30.0 * out), 0.0, Vector2(1.0 + 0.15 * out, up * (1.0 - 0.6 * out)))
	var lit := StageLook.light_now() * DULL
	lit.a = up * (1.0 - out)
	PilsalSealArt.paint(self, body, lit, 0.5)
	var w := body * PilsalSealArt.WIDE
	var h := body * PilsalSealArt.TALL
	var foot := Vector2(0, body * PilsalSealArt.SUNK)
	for c in CRACKS:  # 검은 틈 + 왼쪽 가장자리의 얼음빛 한 줄
		var a := foot + Vector2(c.x * w, -c.y * h).rotated(PilsalSealArt.LEAN)
		var b := foot + Vector2(c.z * w, -c.w * h).rotated(PilsalSealArt.LEAN)
		_ink.along(InkPaint.BOLT, a + Vector2(-2.5, -1.5), b + Vector2(-2.5, -1.5), 15.0, Color(0.88, 0.95, 1.0, 0.7 * lit.a), 0.05)
		_ink.along(InkPaint.BOLT, a, b, 17.0, Color(INK, lit.a), 0.05)
	_ink.flush(self)
	draw_set_transform(Vector2.ZERO)
