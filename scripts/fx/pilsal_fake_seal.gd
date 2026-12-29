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
const TURNS: Array[float] = [70.0, -70.0, 85.0, -85.0, 55.0, -55.0, 100.0, -100.0]
const APART := 260.0
## 금 넷 (몸 폭·키의 몫: 시작 → 끝): 어깨에서 밑동까지 가로지른다.
const CRACKS: Array[Vector4] = [Vector4(-0.42, 0.98, 0.08, 0.5), Vector4(0.08, 0.5, 0.4, 0.08), Vector4(0.08, 0.5, -0.36, 0.24), Vector4(0.4, 0.9, 0.08, 0.5)]

var target: WeakRef
var boss: WeakRef
var near := 115.0
var body := 22.0
var _t := 0.0
var _by := 0.0
var _end := -1.0
var _ink := StrokeBatch.new()


## 진짜가 설 자리 (순수, pick = 쪽 → 설 수 있는 자리): 가짜(far = 늘 솟던 맞은편)보다 영웅에게 farther 넘게 가깝고 가짜와 APART 넘게 떨어진 첫 자리.
## 맞은편이 그 둘레에서 가장 멀어, 가짜를 옆에 세우면 진짜보다 멀 수가 없다 (검토 12-28). 없으면 INF: 가짜 없이 진짜가 맞은편에.
static func split(far: Vector2, boss: Vector2, hero: Vector2, d: PilsalAnswerData, pick: Callable) -> Vector2:
	for deg in TURNS:
		var at: Vector2 = pick.call((far - boss).rotated(deg_to_rad(deg)))
		if at.is_finite() and far.distance_to(hero) >= at.distance_to(hero) + d.fake_farther and at.distance_to(far) >= APART:
			return at
	return Vector2.INF


static func stand(e: Enemy, real: Enemy, at: Vector2, p: Player, d: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or e.get_parent() == null:  # 그림 없는 판
		return
	clear(e)
	var n := PilsalFakeSeal.new()
	n.target = weakref(p)
	n.boss = weakref(e)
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
	if boss and boss.get_ref() == null:  # 구역이 넘어가 대장이 지워졌다
		crumble()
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
