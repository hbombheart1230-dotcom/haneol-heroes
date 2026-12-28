class_name HurtVignette
extends Control
## 화면 가장자리 물듦: 가벼운 맞음(불·독)·필살 맞음(원소 빛)·장면 끝 번짐. 보통 맞음은 12-25에 뺐다 — 금빛 바닥·기술에 묻히고
## 멈춤 첫 틀에 바로 꺼졌다 (맞은 순간은 HurtCue가 알린다). 실제 시간으로 줄어든다 (타격 멈춤·슬로에 늘어지지 않게).
## 수치는 CombatFeelData.reaction (vignette_*).

@export var player: Player

var _left: float = 0.0
## 이번 물듦의 진하기 배율 (가벼운 맞음은 DeathBeatData.light_vignette_mult).
var _mult: float = 1.0
## 번짐(spread): 이 시간(실제 초) 동안 가장자리 먹이 차오르다 끝에 빠진다 (물결 끝·쓰러짐 장면 끝 박자). 0이면 맞음 물듦.
var _span: float = 0.0
## 안쪽 겹의 색 (알파 0 = 평소 색): 필살에 맞으면 그 대장 원소 빛 (12-24).
var _tint := Color(0, 0, 0, 0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if player:
		player.light_hurt.connect(func(_a: int) -> void: flash(DeathBeatData.get_default().light_vignette_mult))


const GROUP := &"hurt_vignette"


func flash(mult: float = 1.0) -> void:
	if _left > 0.0 and (_mult > mult or _span > 0.0):  # 진한 물듦·장면 번짐이 걸려 있으면 가벼운 것이 덮지 않는다
		return
	_mult = mult
	_span = 0.0
	_tint = Color(0, 0, 0, 0)
	_left = Feedback.feel_data().reaction_data().vignette_time
	queue_redraw()


## 장면 끝 먹 번짐: seconds(실제 초) 동안 앞 40%에 차올라 머물다 끝 25%에 빠진다. 진하기 = 맞음 물듦 × mult.
func spread(seconds: float, mult: float) -> void:
	if seconds <= 0.0 or mult <= 0.0:
		return
	_mult = mult
	_span = seconds
	_tint = Color(0, 0, 0, 0)
	_left = seconds
	queue_redraw()


## 장면 안의 가장자리 물듦 모두에 번짐 (없으면 아무 일도 없음 — 시뮬·시험 안전).
static func spread_all(tree: SceneTree, seconds: float, mult: float) -> void:
	if tree:
		for v in tree.get_nodes_in_group(GROUP):
			(v as HurtVignette).spread(seconds, mult)


## 필살에 맞음: 가장자리에 그 대장 원소 빛 (없으면 아무 일도 없음).
static func tint_all(tree: SceneTree, color: Color, mult: float) -> void:
	if tree:
		for v in tree.get_nodes_in_group(GROUP):
			(v as HurtVignette).flash(mult)
			(v as HurtVignette)._tint = color


## 판이 끝나 멈춘다: 바로 걷는다 (멈추면 이 시계도 서서, 덜 빠진 물듦이 결과 판 위에 그대로 남았다. 출시 눈 확인 12-28).
static func clear_all(tree: SceneTree) -> void:
	if tree:
		for v in tree.get_nodes_in_group(GROUP):
			(v as HurtVignette)._left = 0.0
			(v as HurtVignette).queue_redraw()


## 지금 진하기 (0~1 × vignette_alpha).
func strength() -> float:
	var d := Feedback.feel_data().reaction_data()
	if _left <= 0.0:
		return 0.0
	if _span > 0.0:
		var u := 1.0 - _left / _span
		return d.vignette_alpha * _mult * minf(clampf(u / 0.4, 0.0, 1.0), clampf((1.0 - u) / 0.25, 0.0, 1.0))
	if d.vignette_time <= 0.0:
		return 0.0
	return d.vignette_alpha * _mult * _left / d.vignette_time


func step(real_delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - real_delta, 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	# 세상이 멈추는 첫 틀은 delta가 아직 제 빠르기라 0.3초 넘게 셈해져 물듦이 나오자마자 꺼진다: 한 틀은 1/30초까지만
	step(minf(delta / maxf(Engine.time_scale, 0.001), 1.0 / 30.0))


func _draw() -> void:
	var a := strength()
	if a <= 0.0:
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var db := DeathBeatData.get_default()  # 두 겹: 바깥 먹빛(밝은 바닥) + 안쪽 금빛(어두운 바닥)
	BossBanner.draw_edge_glow(self, vp, db.edge_dark, a * db.edge_dark_mult, db.hurt_dark_depth)
	BossBanner.draw_edge_glow(self, vp, _tint if _tint.a > 0.0 else Feedback.feel_data().reaction_data().edge_color(), a * (_tint.a if _tint.a > 0.0 else 1.0), db.hurt_gold_depth)
