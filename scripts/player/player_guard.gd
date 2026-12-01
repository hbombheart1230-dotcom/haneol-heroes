class_name PlayerGuard
extends Node2D
## 막기 (판 안 패 "막기", HeroData.guard_charges): 영웅 둘레 먹 고리가 맞는 순간 한 번 막고 깨진다.
## 숨 고르기마다 다시 찬다 (RunLevels.plan_break → refill). 패를 고르면 늘어난 만큼 바로 찬다.
## 예전 "강건 최대 체력 +25"(안 보이는 체력) 대신 보이는 방어 (사용자 2026-12-01 "보이지도 않는 방어력은 올릴 필요 없어").
## 수치는 GuardLook(색·크기·시간)과 영웅 데이터(guard_charges)에. RunBuild.begin이 영웅 아래에 붙인다.

const NODE_NAME := "Guard"
## 고리 반지름(몸 반지름 배), 고리 사이(px), 굵기, 색, 깨질 때 퍼지는 시간·크기, 막은 뒤 무적(초).
const RING_K := 1.25
const RING_GAP := 9.0
const WIDTH := 5.0
const COLOR := Color(0.1, 0.09, 0.11, 0.75)
const GLOW := Color(0.85, 0.8, 0.6, 0.55)
const BREAK_TIME := 0.35
const BREAK_GROW := 1.8
const INVULN := 0.6

var player: Player
## 지금 남은 막기, 마지막으로 본 최대 (패로 늘면 그만큼 바로 채운다).
var left: int = 0
var _cap: int = 0
var _break_t: float = -1.0
var _t: float = 0.0


static func attach(p: Player) -> PlayerGuard:
	if p == null:
		return null
	var old := p.get_node_or_null(NODE_NAME) as PlayerGuard
	if old:
		old.refill()
		return old
	var g := PlayerGuard.new()
	g.name = NODE_NAME
	g.player = p
	g.z_index = -1  # 몸 아래
	p.add_child(g)
	g.refill()
	return g


## 영웅이 맞으려는 순간 (Player._take_hit): 막기가 남았으면 하나 쓰고 true (피해 없음).
static func block(p: Player) -> bool:
	var g := p.get_node_or_null(NODE_NAME) as PlayerGuard if p else null
	return g != null and g.consume()


func cap() -> int:
	return maxi(player.hero.guard_charges, 0) if player and player.hero else 0


func refill() -> void:
	_cap = cap()
	left = _cap
	queue_redraw()


func consume() -> bool:
	_sync()
	if left <= 0:
		return false
	left -= 1
	_break_t = 0.0
	player.grant_invulnerability(INVULN)
	if Feedback.instance:
		Feedback.instance.play(&"confirm_big", 0.0)
		Feedback.instance.add_trauma(0.25)
	queue_redraw()
	return true


## 패로 최대가 늘면 늘어난 만큼 바로 채운다.
func _sync() -> void:
	var c := cap()
	if c > _cap:
		left += c - _cap
	_cap = c
	left = mini(left, _cap)


func _process(delta: float) -> void:
	_t += delta
	_sync()
	if _break_t >= 0.0:
		_break_t += delta
		if _break_t > BREAK_TIME:
			_break_t = -1.0
	if left > 0 or _break_t >= 0.0:
		queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var r := player.body_radius * RING_K
	var foot := Vector2(0, player.body_radius * 0.5)
	for i in left:
		var rr := r + i * RING_GAP + sin(_t * 3.0 + i) * 1.5
		draw_arc(foot, rr + 2.0, 0.0, TAU, 40, GLOW, WIDTH + 3.0, true)
		draw_arc(foot, rr, 0.0, TAU, 40, COLOR, WIDTH, true)
	if _break_t >= 0.0:
		var k := _break_t / BREAK_TIME
		var br := r + left * RING_GAP
		draw_arc(foot, br * (1.0 + (BREAK_GROW - 1.0) * k), 0.0, TAU, 40, Color(COLOR, COLOR.a * (1.0 - k)), WIDTH * (1.0 - k) + 1.0, true)
