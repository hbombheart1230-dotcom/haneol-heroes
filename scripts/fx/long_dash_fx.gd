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
		GameTime.stop(tree, d.start_stop, d.start_stop_scale)
	if Feedback.instance and d.sfx != &"":
		Feedback.instance.play(d.sfx, 0.08)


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
	draw_line(a, b, Color(d.trail_ink, d.trail_ink.a * f), d.trail_width * (0.6 + 0.4 * f))
	draw_line(a, b, Color(d.trail_gold, d.trail_gold.a * f), d.trail_core_width)
	for i in d.ghosts:  # 먹 잔상: 끝으로 갈수록 진하게
		var p := a.lerp(b, (i + 0.5) / maxf(d.ghosts, 1))
		draw_circle(p, d.ghost_radius * f * (0.5 + 0.1 * i), Color(d.trail_ink, 0.35 * f * (i + 1) / maxf(d.ghosts, 1)))
	var ang := (b - a).angle()
	for i in d.splash:  # 끝 먹 튐: 나가는 쪽으로 부채처럼 퍼진다
		var off := Vector2.from_angle(ang + (i - (d.splash - 1) * 0.5) * 0.35) * (30.0 + 60.0 * (1.0 - f))
		draw_circle(b + off, d.splash_radius * f, Color(d.trail_ink, 0.9 * f))
