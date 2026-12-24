class_name DashEmptyCue
extends Node
## 내닫기 칸이 비어 튕긴 신호 (DashEmptyCueData): 영웅 발밑에서 튕긴 쪽으로 푸석한 붓 먼지 + 몸이 4~6px 움찔 + 낮고 마른 소리 + 아주 약한 진동.
## 칸 점 흔들림은 Hud가 DashEmptyGate.pulse를 읽어 그린다. 그림·소리만: 자리·판정·칸은 그대로. PlayerGroundFx 아래에 붙는다 → 실제 판에서만.
## 칸이 없어 막혔을 때만 (Player.dash_blocked), 맞고 날아가는 중·멈춤·판 끝에는 없다. 시뮬(GameTime.clock)은 그림을 만들지 않는다.

var player: Player
var ground: PlayerGroundFx
var data: DashEmptyCueData
var _t := 99.0
var _dir := Vector2.ZERO
var _kick := Vector2.ZERO  # 움찔로 그림이 물러나 있는 거리 (지금 더해 둔 값)
var _weak: Dictionary = {}  # 줄인 먼지 모양 (원본 id → 사본)


func _ready() -> void:
	if data == null:
		data = DashEmptyCueData.get_default()
	if player:
		player.dash_blocked.connect(_on_blocked)


func _view() -> Node2D:
	return player.get_node_or_null("PlayerView") as Node2D if is_instance_valid(player) else null


func _allowed() -> bool:
	if data == null or not data.show or GameTime.clock.is_valid() or player == null or not is_instance_valid(player):
		return false
	if player.is_dead() or player.knock.active() or not is_inside_tree() or get_tree().paused:
		return false
	var m: Node = ground.get_parent() if ground else null
	var st := m.get("state") as GameState if m else null
	return st == null or st.is_playing()


func _on_blocked(dir: Vector2) -> void:
	if not _allowed() or not player.dash.empty_gate.try_fire(data.gap, data.duration):
		return
	FirstTimeTip.notify(&"dash_empty")  # 처음 한 번: 내닫기에 칸이 있다는 것
	if data.sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.sfx, 0.0, data.sfx_pitch)
	HapticPlayer.cue(Feedback.instance, &"dash_empty", data.haptic_ms, data.haptic_amp)
	if player.is_dashing():  # 내닫는 중이면 먼지·움찔은 건너뜀 (몸이 이미 가는 중)
		return
	_dir = dir.normalized() if dir.length_squared() > 0.0001 else player.facing
	_t = 0.0
	if ground:
		ground.puff(_weak_dust(ground.step), -_dir)  # 먼지는 튕긴 반대쪽으로 퍼진다


func _process(delta: float) -> void:
	if _t >= data.nudge_time:
		_stop()
		return
	if not _allowed():
		_stop()
		return
	_t += delta
	var v := _view()
	if v == null:
		return
	var kick := _dir * data.nudge_px * sin(PI * clampf(_t / maxf(data.nudge_time, 0.001), 0.0, 1.0))
	v.position += kick - _kick  # 더하고 빼기 (움찔·몸 움직임이 같은 자리를 써도 틀어지지 않게, HeroCcReact와 같은 방식)
	_kick = kick


func _stop() -> void:
	if _kick != Vector2.ZERO:
		var v := _view()
		if v:
			v.position -= _kick
		_kick = Vector2.ZERO
	_t = 99.0


## 있는 붓 먼지(멈춤 먼지, 없으면 내닫기 먼지)를 줄인 사본 (새 그림 없음, 처음 한 번만 만든다).
func _weak_dust(step: StepFxData) -> SkillVfxData:
	var src: SkillVfxData = null
	if step:
		src = step.stop_vfx if step.stop_vfx else step.dash_vfx
	if src == null:
		return null
	var id := src.get_instance_id()
	if not _weak.has(id):
		var k := data.dust_scale
		var d := src.duplicate() as SkillVfxData
		d.count = maxi(int(ceil(src.count * k)), 1)
		d.speed = src.speed * k
		d.size = src.size * k
		d.life = src.life * k
		d.decal_size = src.decal_size * k
		d.glow = src.glow * k
		d.color = data.dust_color
		d.color_end = Color(data.dust_color, 0.0)
		d.aim = SkillVfxData.Aim.FORWARD
		d.spread_deg = data.dust_spread_deg
		_weak[id] = d
	return _weak[id]
