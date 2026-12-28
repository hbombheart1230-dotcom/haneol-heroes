class_name SundialFx
extends Node2D
## 해시계 멈춤 숏폼 연출 (사용자 2026-12-05 해시계 A+C, 그림·소리만 — 판정·피해·느려짐은 SundialSkill 그대로):
## A. 그림자 바늘이 눈금을 지날 때마다 그 눈금 자리에 금빛 십이지 글자가 떠올랐다 사라진다 (FxLayer 글자).
## C. 느려진 적마다 머리 위에 금빛 시계 바늘이 느려짐이 풀릴 때까지 천천히 돌다가 꼬리부터 마르고, 화면 네 귀퉁이에 먹이 1초 스몄다 걷히며, 끝날 때 '째깍'.

const OWNER := &"sundial_hand"  # 적마다 바늘은 하나: 다시 걸면 새 바늘이 이어받는다
const CORNER: Array[float] = [4.0, 3.1, 3.4, 4.3]  # 귀퉁이마다 얼룩 크기 (skill.edge_px의 배)
const DRY_SOFT := 0.3  # 마르는 끝이 옅어지는 폭 (그림 길이의 비율)

var skill: SundialSkill
var _marks: Array[WeakRef] = []
var _slowed: Array[bool] = []  # 걸 때 정말 느려졌나 (우두머리는 느려지지 않는다)
var _dry := PackedFloat32Array()  # 마르기 시작하고 지난 초 (-1 = 아직 도는 중)
var _turn := PackedFloat32Array()  # 표마다 바늘이 돈 각: 멈춘 적의 바늘은 서 있다가 풀리면 다시 돈다 (멈춘 시간)
var _age: float = 0.0
var _life: float = 1.0
var _ticked: bool = false
var _ink := InkBatch.new()


## 발동 한 번: 글자는 run의 눈금에 엮고, 바늘 표시·가장자리 번짐 노드를 세계에 붙인다. 반환: 만든 노드 (꺼져 있으면 null).
static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, targets: Array[Enemy], run: SweepRun) -> SundialFx:
	if s.zodiac != "" and run and ctx.fx:
		var fx := ctx.fx
		var v := s.vfx_impact
		var ticks := v.tick_count if v else 0
		if ticks > 0:
			var start_ang := ctx.player.facing.angle() if ctx.player and ctx.player.facing.length_squared() > 0.0001 else -PI * 0.5
			var dir_sign := v.piece_dir
			var r := s.radius * s.zodiac_reach
			var glyph := func(i: int) -> void:
				var p := center + Vector2.from_angle(start_ang + dir_sign * TAU * i / ticks) * r
				fx.add_label(p, s.zodiac[i % s.zodiac.length()], s.zodiac_color, s.zodiac_size, s.zodiac_dur)
			var old := run.on_tick
			run.on_tick = func(i: int) -> void:
				if old.is_valid():
					old.call(i)
				glyph.call(i)
			glyph.call(0)  # 0번 눈금은 SweepRun이 만들며 이미 지났다
	if s.mark_time <= 0.0 and s.edge_time <= 0.0:
		return null
	var n := SundialFx.new()
	n.skill = s
	for en in targets:
		n._marks.append(weakref(en))
		n._turn.append(0.0)
		n._slowed.append(en._slow_left > 0.0)
		n._dry.append(-1.0)
		en.set_meta(OWNER, n.get_instance_id())
	n._life = maxf(s.mark_time, s.edge_time)
	ctx.add_to_world(n, center)
	n.z_as_relative = false
	n.z_index = 5  # 적 위 (FxLayer와 같은 층)
	return n


func _process(delta: float) -> void:
	_age += delta
	var left := false
	var turning := false  # 아직 느려진 적의 바늘이 하나라도 도나
	var freed := false
	for i in _marks.size():
		var e := _hand_of(i)
		if e == null:
			continue
		if _dry[i] >= 0.0:
			_dry[i] += delta
		elif not is_slowed(e, i):
			_dry[i] = 0.0
			freed = true
		left = left or _dry[i] < skill.mark_dry
		turning = turning or _dry[i] < 0.0
		if not (skill.freeze_time > 0.0 and e.is_stunned()):
			_turn[i] += skill.mark_spin * delta
	if (freed and not turning) or (_marks.is_empty() and _age >= skill.mark_time and skill.mark_time > 0.0):  # 마지막 적이 풀릴 때 한 번
		_tick_tock()
	if _age >= _life and not left:
		queue_free()
		return
	queue_redraw()


## 이 연출이 그리는 i번째 바늘의 적. 쓰러졌거나, 새 해시계가 이어받았거나, 다 말랐으면 null.
func _hand_of(i: int) -> Enemy:
	var e: Enemy = MetaRef.valid(_marks[i].get_ref()) as Enemy
	if skill.mark_time <= 0.0 or e == null or not e.health or not e.health.is_alive() or _dry[i] >= skill.mark_dry:
		return null
	return e if int(e.get_meta(OWNER, 0)) == get_instance_id() else null


## 아직 바늘이 돌 때인가: 느려짐이 남았나 (남는 그늘이 이어 늦추면 바늘도 그때까지). 느려지지 않는 적은 mark_time까지.
func is_slowed(e: Enemy, i: int) -> bool:
	if not _slowed[i]:
		return _age < skill.mark_time
	return e._slow_left > 0.0


func _tick_tock() -> void:
	if _ticked:
		return
	_ticked = true
	if skill.release_sfx != &"" and Feedback.instance:
		Feedback.instance.play(skill.release_sfx, 0.0, skill.release_pitch)  # '째깍'


func _draw() -> void:
	_draw_edge()
	var art := skill.mark_art
	if art == null:
		return
	var a := clampf(_age / 0.12, 0.0, 1.0)
	var boost := 1.0 + minf(0.5, (skill.expose_bonus + skill.expose_steady) * 1.5)  # 받는 피해가 늘어난 표는 더 크고 또렷하게 (12-23)
	var w := skill.mark_size * boost
	var h := w * art.get_height() / maxf(art.get_width(), 1.0)
	for i in _marks.size():
		var en := _hand_of(i)
		if en == null:
			continue
		var p := to_local(en.global_position) + Vector2(0, -skill.mark_lift)
		draw_set_transform(p, _turn[i], Vector2.ONE)  # 시계 바늘이 천천히 돈다
		var c := Color(skill.mark_color, minf(skill.mark_color.a * boost, 1.0) * a)
		if _dry[i] < 0.0:
			draw_texture_rect(art, Rect2(0.0, -h * 0.5, w, h), false, c)
		else:
			_draw_drying(art, w, h, c, _dry[i] / maxf(skill.mark_dry, 0.01))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 마르는 바늘: 꼬리(돌림 축)에서 끝으로 지워져 간다. 지워지는 자리는 자른 선이 아니라 옅어지는 띠.
func _draw_drying(art: Texture2D, w: float, h: float, c: Color, k: float) -> void:
	var at := lerpf(-DRY_SOFT, 1.0, clampf(k, 0.0, 1.0))
	var clear := Color(c, 0.0)
	for seg: Array in [[at, at + DRY_SOFT, clear, c], [at + DRY_SOFT, 1.0, c, c]]:
		var u0 := maxf(seg[0], 0.0)
		var u1 := minf(seg[1], 1.0)
		if u1 <= u0:
			continue
		var span := maxf(float(seg[1]) - float(seg[0]), 0.001)
		var c0: Color = (seg[2] as Color).lerp(seg[3], (u0 - float(seg[0])) / span)
		var c1: Color = (seg[2] as Color).lerp(seg[3], (u1 - float(seg[0])) / span)
		draw_primitive(PackedVector2Array([Vector2(u0 * w, -h * 0.5), Vector2(u1 * w, -h * 0.5), Vector2(u1 * w, h * 0.5), Vector2(u0 * w, h * 0.5)]),
			PackedColorArray([c0, c1, c1, c0]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), art)


## 화면 네 귀퉁이에서 먹이 스몄다 걷힌다 (37: 붓 띠 넷을 늘린 곧은 테가 네모로 보였다). 세계 좌표로 지금 보이는 화면 귀퉁이에 그려
## HUD(기술 단추·체력)보다 아래에 깔린다 (검토: CanvasLayer 4는 HUD 위를 덮었다). 그리기 한 번.
func _draw_edge() -> void:
	if skill.edge_thick <= 0.0 or _age >= skill.edge_time:
		return
	var k := _age / maxf(skill.edge_time, 0.001)
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var vp := get_viewport_rect().size
	for b: Array in corner_blots(vp, skill.edge_px(), sin(k * PI)):
		var at := to_local(inv * (b[0] as Vector2))
		var half := (b[1] as Vector2) * (to_local(inv * vp).x - to_local(inv * Vector2.ZERO).x) / maxf(vp.x, 1.0)  # 줌이 바뀌어도 화면에서 같은 크기
		_ink.stamp(Transform2D(float(b[2]), at), Rect2(-half, half * 2.0), Color(skill.edge_color, skill.edge_color.a * float(b[3])))
	_ink.flush(self, InkSoftBlot.tex())


## 귀퉁이 얼룩들 (순수, 시험용): [화면 자리, 반 크기, 돌림, 진하기 몫] — 귀퉁이마다 큰 얼룩 하나와 곁에 흘러든 작은 얼룩 둘. 크기가 저마다 달라 테로 이어지지 않는다.
static func corner_blots(vp: Vector2, thick: float, grow: float) -> Array[Array]:
	var out: Array[Array] = []
	for i in 4:
		var side := Vector2(i % 2, i / 2)
		var inward := Vector2(1.0 - 2.0 * side.x, 1.0 - 2.0 * side.y)
		var big := minf(thick * CORNER[i], vp.x * 0.1 * CORNER[i]) * (0.7 + 0.3 * grow)  # 자라도 귀퉁이에만: 변 가운데는 늘 빈다
		var at := side * vp
		out.append([at, Vector2(big, big * 1.25), i * 1.9, grow])
		out.append([at + Vector2(inward.x * big * 0.5, 0.0), Vector2(big * 0.7, big * 0.42), i * 0.4 - 0.6, grow * 0.7])
		out.append([at + Vector2(0.0, inward.y * big * 0.8), Vector2(big * 0.45, big * 0.75), 0.5 - i * 0.3, grow * 0.7])
	return out
