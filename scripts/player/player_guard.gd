class_name PlayerGuard
extends Node2D
## 막기 (판 안 패 "막기", HeroData.guard_charges): 영웅 둘레 먹 고리가 맞는 순간 한 번 막고 깨진다.
## 숨 고르기마다 다시 찬다 (RunLevels.plan_break → refill). 패를 고르면 늘어난 만큼 바로 찬다.
## 예전 "강건 최대 체력 +25"(안 보이는 체력) 대신 보이는 방어 (사용자 2026-12-01 "보이지도 않는 방어력은 올릴 필요 없어").
## 막기 횟수는 영웅 데이터(guard_charges), 막은 뒤 무적은 CombatFeelData.guard_invuln_time. 고리 모양은 아래 그림 상수.
## RunBuild.begin이 영웅의 첫 자식으로 붙인다 (z 0: 바닥(Arena) 위, 몸(PlayerView) 아래).

const NODE_NAME := "Guard"
## 그림: 고리 반지름(몸 반지름 배), 고리 사이(px), 굵기, 색, 깨질 때 퍼지는 시간·크기.
const RING_K := 1.25
const RING_GAP := 9.0
const WIDTH := 5.0
const COLOR := Color(0.1, 0.09, 0.11, 0.75)
const GLOW := Color(0.85, 0.8, 0.6, 0.55)
const BREAK_TIME := 0.35
const BREAK_GROW := 1.8

var player: Player
## 지금 남은 막기, 마지막으로 본 최대 (패로 늘면 그만큼 바로 채운다).
var left: int = 0
## 덧막기 (기본 보상 패 FillerCard.guard_extra, 12-15): 최대를 넘는 막기. 먼저 쓰이고, 다음 숨 고르기(refill)에 사라진다.
var bonus: int = 0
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
	p.add_child(g)
	p.move_child(g, 0)  # 몸(PlayerView)보다 먼저 = 몸 아래. z는 0 그대로 (−1이면 바닥에 가려진다, 검토 2026-12-01)
	g.refill()
	return g


## 덧막기 n번 (다음 숨 고르기까지). 막기가 없는 영웅이면 붙인다.
static func add_bonus(p: Player, n: int) -> void:
	if p == null or n <= 0:
		return
	var g := p.get_node_or_null(NODE_NAME) as PlayerGuard
	if g == null:
		g = attach(p)
	g.bonus += n
	g.queue_redraw()


## 영웅이 맞으려는 순간 (Player._take_hit): 막기가 남았으면 하나 쓰고 true (피해 없음).
static func block(p: Player) -> bool:
	var g := p.get_node_or_null(NODE_NAME) as PlayerGuard if p else null
	return g != null and g.consume()


## 지금 막을 수 있는 횟수 (막기 + 덧막기). 막기를 보고 바꾸는 적(GrowthCounters 잔매)은 이것을 본다.
func remaining() -> int:
	return left + bonus


func cap() -> int:
	return maxi(player.hero.guard_charges, 0) if player and player.hero else 0


func refill() -> void:
	_cap = cap()
	left = _cap
	bonus = 0
	queue_redraw()


func consume() -> bool:
	_sync()
	if bonus > 0:
		bonus -= 1
	elif left > 0:
		left -= 1
	else:
		return false
	_break_t = 0.0
	player.grant_invulnerability(Feedback.feel_data().guard_invuln_time)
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
			queue_redraw()  # 마지막 옅은 고리를 지운다
	if left + bonus > 0 or _break_t >= 0.0:
		queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var r := player.body_radius * RING_K
	var foot := Vector2(0, player.body_radius * 0.5)
	for i in left + bonus:
		var rr := r + i * RING_GAP + sin(_t * 3.0 + i) * 1.5
		# 붓 고리 그림 (선 고리 없음): ink_ring은 거친 원상(띠가 반지름의 약 16%, 2026-12-03)이라 한 겹씩으로 예전 굵기
		InkPaint.ring(self, foot, rr + WIDTH * 0.5 + 3.0, GLOW)
		InkPaint.ring(self, foot, rr + WIDTH * 0.5, COLOR)
	if _break_t >= 0.0:
		var k := _break_t / BREAK_TIME
		var br := r + (left + bonus) * RING_GAP
		InkPaint.ring(self, foot, br * (1.0 + (BREAK_GROW - 1.0) * k), Color(COLOR, COLOR.a * (1.0 - k)))  # 깨져 퍼지는 붓 고리
