class_name SundialFx
extends Node2D
## 해시계 멈춤 숏폼 연출 (사용자 2026-12-05 해시계 A+C, 그림·소리만 — 판정·피해·느려짐은 SundialSkill 그대로):
## A. 그림자 바늘이 눈금을 지날 때마다 그 눈금 자리에 금빛 십이지 글자가 떠올랐다 사라진다 (FxLayer 글자).
## C. 느려진 적마다 머리 위에 금빛 시계 바늘이 천천히 돌고, 화면 가장자리에 먹이 1초 번졌다 걷히며, 끝날 때 '째깍'.

var skill: SundialSkill
var _marks: Array[WeakRef] = []
var _age: float = 0.0
var _life: float = 1.0
var _ticked: bool = false
## 사임당식 (12-20): 바늘·가장자리 먹이 붓처럼 DRAW초 칠함 곡선(1-(1-k)²)으로 그어지고 (먹 → 금), 끝에 꼬리부터 마른다.
const DRAW := 0.24
const INK := Color(0.06, 0.05, 0.08, 1.0)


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
	n._life = maxf(s.mark_time, s.edge_time)
	ctx.add_to_world(n, center)
	n.z_as_relative = false
	n.z_index = 5  # 적 위 (FxLayer와 같은 층)
	return n


func _process(delta: float) -> void:
	_age += delta
	if not _ticked and _age >= skill.mark_time and skill.mark_time > 0.0:
		_ticked = true
		if skill.release_sfx != &"" and Feedback.instance:
			Feedback.instance.play(skill.release_sfx, 0.0, skill.release_pitch)  # '째깍'
	if _age >= _life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_draw_edge()
	var art := skill.mark_art
	if art == null or _age >= skill.mark_time:
		return
	var k := StrokeReveal.ease_out(clampf(_age / DRAW, 0.0, 1.0))  # 바늘이 축에서 끝으로 그어짐
	var dry := clampf((skill.mark_time - _age) / 0.3, 0.0, 1.0)  # 끝 0.3초: 마름
	var w := skill.mark_size * lerpf(1.0, 1.15, clampf(_age / skill.mark_time, 0.0, 1.0))
	var h := w * art.get_height() / maxf(art.get_width(), 1.0)
	var tw := float(art.get_width())
	var col := INK.lerp(skill.mark_color, k * k)  # 먹 → 금 (다 그어질 때 금빛)
	for wr in _marks:
		var en: Enemy = MetaRef.valid(wr.get_ref()) as Enemy
		if en == null or not en.health or not en.health.is_alive():
			continue
		var p := to_local(en.global_position) + Vector2(0, -skill.mark_lift)
		draw_set_transform(p, _age * skill.mark_spin, Vector2.ONE)  # 시계 바늘이 천천히 돈다
		var u0 := 1.0 - dry  # 꼬리(축)부터 마름
		if k > u0:
			draw_texture_rect_region(art, Rect2(w * u0, -h * 0.5, w * (k - u0), h), Rect2(tw * u0, 0.0, tw * (k - u0), art.get_height()),
				Color(col, skill.mark_color.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 화면 가장자리 먹 번짐 (붓 띠 그림 네 줄): 번졌다 걷힌다. 세계 좌표로 지금 보이는 화면 가장자리에 그려
## HUD(기술 단추·체력)보다 아래에 깔린다 (검토: CanvasLayer 4는 HUD 위를 덮었다).
func _draw_edge() -> void:
	var tex := skill.edge_art
	if tex == null or _age >= skill.edge_time:
		return
	var k := _age / maxf(skill.edge_time, 0.001)
	var g := StrokeReveal.ease_out(clampf(_age / DRAW, 0.0, 1.0))  # 사임당식: 네 변이 붓처럼 그어짐, 끝 몫부터 옅어짐
	var c := Color(skill.edge_color, skill.edge_color.a * clampf((1.0 - k) / 0.45, 0.0, 1.0))
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var vp := get_viewport_rect().size
	var tl := to_local(inv * Vector2.ZERO)
	var br := to_local(inv * vp)
	var sz := br - tl
	var t := skill.edge_px() * absf(sz.x) / maxf(vp.x, 1.0)  # 줌이 바뀌어도 화면에서 같은 두께
	var ts := Vector2(tex.get_size())
	var src_x := Rect2(0.0, 0.0, ts.x * g, ts.y)
	draw_set_transform(tl, 0.0, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(0.0, 0.0, sz.x * g, t), src_x, c)
	draw_set_transform(br, PI, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(0.0, 0.0, sz.x * g, t), src_x, c)
	draw_set_transform(Vector2(tl.x, br.y), -PI * 0.5, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(0.0, 0.0, sz.y * g, t), src_x, c)
	draw_set_transform(Vector2(br.x, tl.y), PI * 0.5, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(0.0, 0.0, sz.y * g, t), src_x, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
