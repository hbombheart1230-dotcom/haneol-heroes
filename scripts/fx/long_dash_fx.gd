class_name LongDashFx
extends Node2D
## 긴 내닫기 연출 (사용자 2026-12-01 "확 티 나게"): 시작 순간 짧은 멈춤·북 한 겹, 끝나면 지나간 길에 굵은 먹 꼬리·금빛 줄·먹 잔상·끝 먹 튐과 흔들림.
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다. 기운·신호는 SkillCaster.dash_auto.walk (WalkCharge), 값은 WalkChargeData.

var player: Player
var _walk: WalkCharge
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 99.0


func _process(delta: float) -> void:
	if _walk == null:
		_hook()
	if _t < 99.0:
		_t += delta
		if _walk == null or _t >= _walk.data.trail_life:
			_t = 99.0  # 꼬리가 다 사라졌다: 이 틀에 한 번 지우고 그만 (예전엔 99초까지 빈 그림을 틀마다 다시 그렸다)
		queue_redraw()


func _hook() -> void:
	var c := player.get_node_or_null("SkillCaster") as SkillCaster if player else null
	if c == null or c.dash_auto == null:
		return
	_walk = c.dash_auto.walk
	_walk.long_started.connect(_on_started)
	_walk.long_ended.connect(_on_ended)


func _on_started(_at: Vector2, _dir: Vector2) -> void:
	var d := _walk.data
	var tree := get_tree()
	if d.start_stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, player):  # 멈춤 끔(설정·시뮬)이면 안 멈춤, 묶기 규칙 안에서
		GameTime.stop_world(tree, d.start_stop, d.start_stop_scale, 0.0, false, 0.0, &"dash_start")
	if Feedback.instance and d.sfx != &"":
		Feedback.instance.play(SoundSlots.skill(d.sfx), 0.08)


func _on_ended(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	_t = 0.0
	var fb := Feedback.instance
	if fb and _walk.data.end_trauma > 0.0:
		fb.add_trauma(ImpactFx.capped_trauma(fb.trauma, _walk.data.end_trauma, fb.feel.impact_data().trauma_cap), (to - from).normalized())
	queue_redraw()


func _draw() -> void:
	var d := _walk.data if _walk else null
	if d == null or _t >= d.trail_life or _from.distance_squared_to(_to) < 1.0:
		return
	var f := 1.0 - _t / maxf(d.trail_life, 0.01)
	var a := _from - global_position
	var b := _to - global_position
	var ang := (b - a).angle()
	var len := a.distance_to(b)
	# 붓 그림만 (곧은 선·동그라미 없음): 길 따라 늘인 획 한 장씩, 돌린 좌표에서 그린다.
	_tex(d.trail_tex, a, ang, Rect2(-len * 0.08, -0.5, len * 1.1, 1.0), d.trail_width * d.trail_tex_thick * (0.6 + 0.4 * f), Color(d.trail_ink, d.trail_ink.a * f))
	_tex(d.core_tex, a, ang, Rect2(len * 0.1, -0.5, len * 0.85, 1.0), d.trail_core_width * 2.2, Color(d.trail_gold, d.trail_gold.a * f))
	for i in d.ghosts:  # 먹 잔상: 흩뿌린 먹, 끝으로 갈수록 진하게
		var p := a.lerp(b, (i + 0.5) / maxf(d.ghosts, 1))
		var s := d.ghost_radius * 2.0 * f * (0.5 + 0.1 * i)
		_tex(d.ghost_tex, p, ang, Rect2(-s * 1.5, -0.5, s * 3.0, 1.0), s, Color(d.trail_ink, 0.35 * f * (i + 1) / maxf(d.ghosts, 1)))
	if d.splash > 0:  # 끝 먹 튐: 나가는 쪽 붓 튐 한 장 (번지며 커진다)
		var s := d.splash_radius * 2.0 * sqrt(float(d.splash)) * (1.4 + 0.8 * (1.0 - f))
		_tex(d.splash_tex, b, ang, Rect2(-s * 0.35, -0.5, s, 1.0), s, Color(d.trail_ink, 0.9 * f))


## 붓 그림 한 장: at을 기준으로 ang만큼 돌려, r.x·r.size.x는 길 방향 자리, 세로는 thick (r.y·r.size.y는 thick 배율).
func _tex(t: Texture2D, at: Vector2, ang: float, r: Rect2, thick: float, col: Color) -> void:
	if t == null or col.a <= 0.0:
		return
	draw_set_transform(at, ang, Vector2.ONE)
	draw_texture_rect(t, Rect2(r.position.x, r.position.y * thick, r.size.x, r.size.y * thick), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
