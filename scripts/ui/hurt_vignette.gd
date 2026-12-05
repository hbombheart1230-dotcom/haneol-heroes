class_name HurtVignette
extends Control
## 영웅이 맞으면 화면 가장자리가 잠깐 물든다 (R3, 색은 먹빛: vignette_ink). 실제 시간으로 줄어든다 (타격 멈춤·슬로에 늘어지지 않게).
## 수치는 CombatFeelData.reaction (vignette_*).

@export var player: Player

var _left: float = 0.0
## 이번 물듦의 진하기 배율 (가벼운 맞음은 DeathBeatData.light_vignette_mult).
var _mult: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if player:
		player.hurt.connect(func(_a: int) -> void: flash())
		player.light_hurt.connect(func(_a: int) -> void: flash(DeathBeatData.get_default().light_vignette_mult))


func flash(mult: float = 1.0) -> void:
	if _left > 0.0 and _mult > mult:  # 진한 물듦이 걸려 있으면 가벼운 것이 덮지 않는다
		return
	_mult = mult
	_left = Feedback.feel_data().reaction_data().vignette_time
	queue_redraw()


## 지금 진하기 (0~1 × vignette_alpha).
func strength() -> float:
	var d := Feedback.feel_data().reaction_data()
	if _left <= 0.0 or d.vignette_time <= 0.0:
		return 0.0
	return d.vignette_alpha * _mult * _left / d.vignette_time


func step(real_delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - real_delta, 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	step(delta / maxf(Engine.time_scale, 0.001))


func _draw() -> void:
	var a := strength()
	if a <= 0.0:
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var db := DeathBeatData.get_default()  # 두 겹: 바깥 먹빛(밝은 바닥) + 안쪽 금빛(어두운 바닥)
	BossBanner.draw_edge_glow(self, vp, db.edge_dark, a * db.edge_dark_mult, db.hurt_dark_depth)
	BossBanner.draw_edge_glow(self, vp, Feedback.feel_data().reaction_data().edge_color(), a, db.hurt_gold_depth)
