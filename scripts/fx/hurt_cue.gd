class_name HurtCue
extends Node2D
## 영웅이 맞은 순간 (HurtCueData, 12-25): 화면 가득 먹빛 막을 한 장 깔아 바닥·적·내 효과를 잠깐 가라앉힌다 (영웅·예고·탄은 막 위라 그대로).
## 화면을 읽는 셰이더 없이 네모 한 장 (그리기 +1, 맞은 0.3초만). 이어 맞으면 (HurtCueData.gap) 다시 어두워지지 않고 옅은 어두움이 이어진다.
## 그림만: 시뮬(GameTime.clock)에서는 아무것도 안 한다. 막기로 막은 것·가벼운 맞음(불·독)·쓰러지는 타·필살 맞음(PilsalResult가 맡음)은 안 뜬다.

## 막이 떠 있어 영웅을 올려 그릴 층 (0 = 안 올림). PlayerSpriteLook·HeroHpBar가 읽는다.
static var lift_z := 0
## 맞은 순간 올린 것을 뺀 영웅 그림의 제 층 (HeroOcclusion이 "기술 그림 위의 영웅"인지 볼 때).
static var own_z := 0
## 막 아래 층에 그려지지만 어두워지면 안 되는 예고 (필살 범위·답 표식).
const LIT := &"hurt_cue_lit"
static var _live: HurtCue

var player: Player
var data: HurtCueData
var _veil_ms := -1000000
var _veil_big := false
var _mult := 1.0  # 지금 막의 옅게 하는 몫
var _chain_ms := -1000000  # 이어 맞기가 시작된 때
var _hit_ms := -1000000
var _dimmed := false


static func attach(m: Node, p: Player) -> HurtCue:
	var n := HurtCue.new()
	n.name = "HurtCue"
	n.player = p
	m.add_child(n)
	return n


## 이 맞음은 다른 연출이 맡는다 (필살).
static func cancel() -> void:
	if is_instance_valid(_live):
		_live._clear()


func _enter_tree() -> void:
	_live = self


func _exit_tree() -> void:
	_clear()
	if _live == self:
		_live = null


func _ready() -> void:
	data = data if data else HurtCueData.get_default()
	process_priority = 90  # 영웅·카메라가 움직인 뒤
	z_as_relative = false
	z_index = data.veil_z
	visible = false
	set_process(false)
	if player:
		player.hurt.connect(_on_hurt)
		player.hurt_undone.connect(_let_go)


func _on_hurt(amount: int) -> void:
	if GameTime.clock.is_valid() or player.is_dead():
		return
	show_hit(float(amount) / maxf(player.health.max, 1.0) >= BigMomentData.get_default().hurt_big_share)


## 맞음 하나.
func show_hit(big: bool) -> void:
	var now := GameTime.now_ms()
	var chained := now - _hit_ms < int(data.gap * 1000.0)
	_hit_ms = now
	if not chained:
		_veil_ms = now
		_veil_big = big
		_chain_ms = -1000000
		_mult = 1.0
	elif _chain_ms < _veil_ms:
		_chain_ms = now
	visible = true
	set_process(true)
	_step()


## 지금 막 진하기 (0~1).
func veil_now() -> float:
	var now := GameTime.now_ms()
	var k := data.veil_at((now - _veil_ms) / 1000.0, _veil_big)
	if _chain_ms >= _veil_ms:
		k = maxf(k, data.chain_at((now - _chain_ms) / 1000.0, (now - _hit_ms) / 1000.0))
	return k


func _process(_delta: float) -> void:
	_step()


func _step() -> void:
	var k := veil_now()
	if not is_instance_valid(player) or player.is_dead():
		_clear()
		return
	if k <= 0.0 and GameTime.now_ms() - _hit_ms > int(data.chain_in * 1000.0):  # 이어 맞기는 0에서 스며 오른다
		_hide()
		return
	lift_z = data.hero_z
	var cam := get_viewport().get_camera_2d()
	global_position = cam.get_screen_center_position() if cam else player.global_position
	_mult = minf(_mult, _thin())  # 한 번 옅어지면 새로 어두워질 때까지 다시 진해지지 않는다 (튐 방지)
	k *= _mult
	self_modulate.a = k
	_dim(k)
	queue_redraw()


## 막을 옅게 하는 몫: 큰 적에 가렸거나, 막 아래 예고가 떠 있을 때.
func _thin() -> float:
	var m := data.covered_mult if HeroOcclusion.hero_covered else 1.0
	for n in get_tree().get_nodes_in_group(LIT):
		var c := n as CanvasItem
		if c and c.is_visible_in_tree():
			return minf(m, data.lit_mult)
	return m


func _clear() -> void:
	_hit_ms = -1000000
	_veil_ms = -1000000
	_chain_ms = -1000000
	_hide()


## 봐준 한 대 (LateDodge): 머물지 않고 지금부터 걷힌다. 한 칸에 확 밝아지면 깜빡여 보인다.
func _let_go() -> void:
	var strokes := PaintFlashLayer.shared()
	if strokes:  # 봐준 한 대는 맞은 것이 아니다: 졸병의 획도 걷는다
		strokes.keep_newest(PaintFlashLayer.Layer.FRONT, 0)
	if not visible:
		return
	if _chain_ms >= _veil_ms:  # 이어 맞던 중의 옅은 어두움: 지금부터 걷힌다
		_hit_ms = mini(_hit_ms, GameTime.now_ms() - int(data.gap * 1000.0))
		return
	_hit_ms = -1000000
	_veil_ms = mini(_veil_ms, GameTime.now_ms() - int((data.hold_big if _veil_big else data.hold) * 1000.0))


## 그림만 걷는다 (맞은 때는 남겨 이어 맞기를 알아본다).
func _hide() -> void:
	lift_z = 0
	visible = false
	set_process(false)
	_dim(0.0)


## 막보다 위 층인 내 접점 섬광도 같이 가라앉힌다.
func _dim(k: float) -> void:
	if k <= 0.0 and not _dimmed:
		return
	_dimmed = k > 0.0
	HitImpact.dim(1.0 - k * data.flash_dim)


func _draw() -> void:
	if self_modulate.a <= 0.0:
		return
	var cam := get_viewport().get_camera_2d()
	var half := CameraView.half(get_viewport(), cam) + Vector2(80, 80) if cam else Vector2(500, 800)
	draw_rect(Rect2(-half, half * 2.0), data.veil)  # 화면 밖까지 덮는 막 (모양이 보이는 도형이 아님)
