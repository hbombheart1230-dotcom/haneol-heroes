class_name PlayerGroundFx
extends Node2D
## 영웅 발밑 흔적 (F3 "허공을 걷는 느낌"·"내닫기 흔적이 없다"): 걸음 먼지 (전장 바닥 StepFxData, 달리기 동작 박자),
## 내닫기 출발·도착 먼지, 지나간 길의 영웅 흔적 (DashTrailData·DashTrailDraw) + 결 조각. 영웅보다 먼저 그려 몸 아래에 깔린다 (StageApply가 붙인다).
## 그리는 칸은 Feedback과 같은 것(FxLayer 획·VfxDecals 그림·SkillVfx 조각)을 이 노드 아래에 따로 둔다:
## 공용 이펙트 칸(FxLayer, z 5)은 영웅 위에 그려지므로, 발밑 것은 영웅 바로 앞 칸(z 0)의 제 층에 그려 몸 아래에 깐다.

const GROUP := &"player_ground_fx"

var player: Player
var step: StepFxData
var _phase := 0.0
var _foot := 1.0
var _dash_from := Vector2.ZERO
var _input := false
var _ink: FxLayer
var _decals: VfxDecals
var _puffs: SkillVfx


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
	add_to_group(GROUP)
	var feel := Feedback.feel_data()
	_decals = VfxDecals.new(feel)
	add_child(_decals)
	_puffs = SkillVfx.new(feel)
	add_child(_puffs)
	_ink = FxLayer.new()
	add_child(_ink)
	var tail := WalkChargeTail.new()  # 걸음 기운 붓 획 꼬리 (몸 아래)
	tail.player = player
	add_child(tail)
	var long_fx := LongDashFx.new()  # 긴 내닫기 자국 (몸 아래)
	long_fx.player = player
	add_child(long_fx)
	var cc := HeroCcReact.new()  # 제어당할 때 움찔·소리·묶임 먹 그물 (영웅 제어 B0, 몸 아래)
	cc.player = player
	add_child(cc)
	var knock := HeroKnockFx.new()  # 날아감·뜸: 먹 자취·벽 먹 튐·착지 먼지·눕기 (HeroKnockData)
	knock.player = player
	add_child(knock)
	var cue := DashEmptyCue.new()  # 내닫기 칸이 비어 튕긴 신호 (먼지·움찔·마른 소리, 실제 판에서만)
	cue.player = player
	cue.ground = self
	add_child(cue)
	var voice := HeroVoice.new()  # 영웅 기합 (HeroData.voice, 실제 판에서만)
	voice.player = player
	add_child(voice)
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
	if t == null or _ink == null or _dash_from.distance_to(to) < t.min_length:
		return
	var dir := (to - _dash_from).normalized()
	var foot := Vector2(0, player.body_radius * 0.5)  # 발 높이쯤, 끝은 몸 앞에서 멈춘다 (몸 위로 획이 덮이지 않게)
	var end := to - dir * player.body_radius * 1.2 + foot
	DashTrailDraw.draw(_ink, t, _dash_from + foot, end)  # 영웅마다 모양 (물결·번개·별가루·먹 붓)
	if t.flavor_vfx:
		for i in t.flavor_count:  # 길을 따라 고르게
			var p := _dash_from.lerp(to, (i + 0.5) / maxf(t.flavor_count, 1))
			_burst(t.flavor_vfx, p, dir)


## 방금 내닫기가 구역 넘기가 되었다 (ZoneHop._hop, 내닫기가 끝난 그 틀): 흔적이 on_hop이 아니면 그려지기 전에 거둔다. 먼지·결 조각은 그대로.
func hop_off() -> void:
	var t := _trail()
	if t and not t.on_hop and _ink:
		_ink.clear()


func _dust(v: SkillVfxData, at: Vector2, dir: Vector2) -> void:
	if v and player:
		_burst(v, at + Vector2(0, player.body_radius * (step.foot_down if step else 0.8)), dir)


## 영웅 발밑에서 dir 쪽으로 먼지 한 번 (DashEmptyCue: 칸이 비어 튕긴 때).
func puff(v: SkillVfxData, dir: Vector2) -> void:
	_dust(v, player.global_position, dir)


## 모으기 박힘 먼지 (ChargePlant): 멈춤 먼지를 걷던 쪽으로 + 무거운 발소리. 걷지 않았으면 제자리 먼지.
func plant_dust(v: Vector2) -> void:
	if step == null or player == null:
		return
	_dust(step.stop_vfx if step.stop_vfx else step.dash_vfx, player.global_position, v.normalized() if v.length_squared() > 1.0 else Vector2.DOWN)
	_sound(0.8)


## Feedback.vfx_burst와 같은 두 층 (그림 + 조각), 다만 영웅 아래.
func _burst(v: SkillVfxData, at: Vector2, dir: Vector2) -> void:
	if _decals:
		_decals.burst(v, at, dir)
	if _puffs:
		_puffs.burst(v, at, dir)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		queue_free()
		return
	_start_stop()
	_steps(delta)


## 출발 먼지 (뒤로 차고 나감), 달리다 멈출 때 미끄러짐 먼지 + 발소리 한 번 (MoveBodyData와 같은 문턱).
func _start_stop() -> void:
	var has_input := player.move_input.length() > 0.1 and not player.walk_locked and not player.cc_guard.rooted()  # 묶이면 선 자세 (PlayerPose와 같음)
	var was := _input
	_input = has_input
	if step == null or player.is_dashing() or player.hero == null or has_input == was:
		return
	var md := MoveBodyData.of(player.hero)
	var v := player.walk_velocity()
	if has_input:
		var dir := player.move_input.normalized()
		_dust(step.start_vfx if step.start_vfx else step.dash_vfx, player.global_position, -dir)
	elif v.length() > player.move_speed * md.stop_min_ratio:
		_dust(step.stop_vfx if step.stop_vfx else step.dash_vfx, player.global_position, v.normalized())
		_sound(1.0)


func _sound(pitch: float) -> void:
	if step and step.step_sfx != &"" and Feedback.instance:
		Feedback.instance.play(step.step_sfx, 0.08, pitch)


## 걸음 먼지·발소리: 달리기 한 바퀴(구운 시트 run 길이) × 지금 동작 배율로 박자를 세어 디딜 때마다 한 번 (왼발·오른발 번갈아).
## 박자 셈은 MoveBody.step_rate (몸 떠오름과 같은 셈).
func _steps(delta: float) -> void:
	if step == null or step.step_vfx == null or player.is_dashing() or player.hero == null or player.cc_guard.rooted():
		_phase = 0.0
		return
	var ratio := player.walk_velocity().length() / maxf(player.move_speed, 1.0)
	if ratio < step.min_speed:
		_phase = 0.0
		return
	var view := player.get_node_or_null("PlayerView")
	var speed: float = view.call("run_anim_speed") if view and view.has_method("run_anim_speed") else 1.0
	_phase += delta * MoveBody.step_rate(player.hero, speed, MoveBodyData.of(player.hero).steps_per_cycle)
	if _phase >= 1.0:
		_phase -= 1.0
		_foot = -_foot
		var v := player.walk_velocity().normalized()
		var at := player.global_position + v.orthogonal() * step.foot_side * _foot - v * step.step_back_px  # 디딘 발 옆, 몸 뒤로
		_dust(step.step_vfx, at, -v)
		_sound(step.step_pitch.x if _foot < 0.0 else step.step_pitch.y)

