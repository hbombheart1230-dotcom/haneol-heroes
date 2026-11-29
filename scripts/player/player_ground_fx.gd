class_name PlayerGroundFx
extends Node2D
## 영웅 발밑 흔적 (F3 "허공을 걷는 느낌"·"내닫기 흔적이 없다"): 걸음 먼지 (전장 바닥 StepFxData, 달리기 동작 박자),
## 내닫기 출발·도착 먼지, 지나간 길의 먹 붓 획 + 영웅 결 조각 (DashTrailData). 영웅보다 먼저 그려 몸 아래에 깔린다 (StageApply가 붙인다).
## 조각은 Feedback.vfx_burst, 획은 Feedback.vfx_stroke (치는 내닫기 칼 궤적과 같은 공용 이펙트 칸) — 둘 다 있는 것 재사용.

var player: Player
var step: StepFxData
var _phase := 0.0
var _foot := 1.0
var _dash_from := Vector2.ZERO


static func attach(parent: Node, p: Player, st: StepFxData) -> PlayerGroundFx:
	var fx := PlayerGroundFx.new()
	fx.player = p
	fx.step = st
	parent.add_child(fx)
	p.tree_exiting.connect(fx.queue_free, CONNECT_ONE_SHOT)  # 영웅과 함께 사라진다 (영웅 아래 칸에 두지 않는 것은 몸 아래에 그리려고)
	if p.get_parent() == parent:
		parent.move_child(fx, p.get_index())  # 영웅 바로 앞 = 영웅 아래에 그린다
	return fx


func _ready() -> void:
	if player:
		player.dash_started.connect(_on_dash_started)
		player.dash_ended.connect(_on_dash_ended)


func _trail() -> DashTrailData:
	return player.hero.dash_trail if player and player.hero else null


func _on_dash_started(_dir: Vector2) -> void:
	_dash_from = player.global_position
	_dust(step.dash_vfx if step else null, player.global_position, -_dir)


func _on_dash_ended() -> void:
	var to := player.global_position
	_dust(step.dash_vfx if step else null, to, (to - _dash_from).normalized())
	var t := _trail()
	if t == null or _dash_from.distance_to(to) < t.min_length:
		return
	var dir := (to - _dash_from).normalized()
	var foot := Vector2(0, player.body_radius * 0.5)  # 발 높이쯤, 끝은 몸 앞에서 멈춘다 (몸 위로 획이 덮이지 않게)
	var end := to - dir * player.body_radius * 1.2 + foot
	Feedback.vfx_stroke(_dash_from + foot, end, t.width, t.life, t.ink_color)
	Feedback.vfx_stroke(_dash_from + foot, end, t.width * t.core, t.life * 0.8, t.stroke_color)
	if t.flavor_vfx:
		for i in t.flavor_count:  # 길을 따라 고르게
			var p := _dash_from.lerp(to, (i + 0.5) / maxf(t.flavor_count, 1))
			Feedback.vfx_burst(t.flavor_vfx, p, (to - _dash_from).normalized())


func _dust(v: SkillVfxData, at: Vector2, dir: Vector2) -> void:
	if v and player:
		Feedback.vfx_burst(v, at + Vector2(0, player.body_radius * (step.foot_down if step else 0.8)), dir)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		queue_free()
		return
	_steps(delta)


## 걸음 먼지: 달리기 한 바퀴(구운 시트 run 길이) × 지금 동작 배율로 박자를 세어 디딜 때마다 한 번 (왼발·오른발 번갈아).
func _steps(delta: float) -> void:
	if step == null or step.step_vfx == null or player.is_dashing() or player.hero == null:
		_phase = 0.0
		return
	var ratio := player.walk_velocity().length() / maxf(player.move_speed, 1.0)
	if ratio < step.min_speed:
		_phase = 0.0
		return
	var sheet := player.hero.sprite_sheet
	var i := sheet.anim_names.find("run") if sheet else -1
	var cycle := sheet.frame_counts[i] / maxf(sheet.fps[i], 1.0) if i >= 0 else 0.5
	var view := player.get_node_or_null("PlayerView")
	var speed: float = view.call("run_anim_speed") if view and view.has_method("run_anim_speed") else 1.0
	_phase += delta * speed * maxf(step.steps_per_cycle, 1) / maxf(cycle, 0.05)
	if _phase >= 1.0:
		_phase -= 1.0
		_foot = -_foot
		var v := player.walk_velocity().normalized()
		var at := player.global_position + v.orthogonal() * step.foot_side * _foot
		_dust(step.step_vfx, at, -v)

