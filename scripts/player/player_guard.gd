class_name PlayerGuard
extends Node2D
## 막기 (판 안 패 "막기", HeroData.guard_charges): 맞는 순간 한 번 막는다. 남은 수는 초상 옆 작은 붓 방패 (HeroBadge),
## 막은 순간은 맞은 쪽에 금 가는 붓 방패 + "막았다" (GuardStroke). 예전 발밑 먹 고리는 뺌 (사용자 12-23 "영웅 발밑에 검정 고리 뭔지").
## 숨 고르기마다 다시 찬다 (RunLevels.plan_break → refill). 패를 고르면 늘어난 만큼 바로 찬다.
## 예전 "강건 최대 체력 +25"(안 보이는 체력) 대신 보이는 방어 (사용자 2026-12-01 "보이지도 않는 방어력은 올릴 필요 없어").
## 막기 횟수는 영웅 데이터(guard_charges), 막은 뒤 무적은 CombatFeelData.guard_invuln_time.
## RunBuild.begin이 영웅의 첫 자식으로 붙인다. 이 마디는 셈만 하고 아무것도 그리지 않는다.

const NODE_NAME := "Guard"

var player: Player
## 지금 남은 막기, 마지막으로 본 최대 (패로 늘면 그만큼 바로 채운다).
var left: int = 0
## 덧막기 (기본 보상 패 FillerCard.guard_extra, 12-15): 최대를 넘는 막기. 먼저 쓰이고, 다음 숨 고르기(refill)에 사라진다.
var bonus: int = 0
var _cap: int = 0
## 이 판에 막은 횟수 (초상 옆 방패가 톡 뛰는 신호, HeroBadge). 덧막기가 숨 고르기에 사라진 것은 안 센다.
var used: int = 0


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
	p.move_child(g, 0)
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


func consume() -> bool:
	_sync()
	if bonus > 0:
		bonus -= 1
	elif left > 0:
		left -= 1
	else:
		return false
	used += 1
	GuardStroke.block_at(player, hit_side(player))
	player.grant_invulnerability(Feedback.feel_data().guard_invuln_time)
	if Feedback.instance:
		var d := GuardStrokeData.get_default()
		Feedback.instance.play(d.sfx, 0.0)
		Feedback.instance.add_trauma(d.trauma)
	return true


## 맞은 쪽 (영웅 → 친 적): 바로 이번 타의 적(HitLog.fresh), 모르거나 옛 기록이면 보는 쪽.
static func hit_side(p: Player) -> Vector2:
	var src := HitLog.fresh() as Node2D
	var to := src.global_position - p.global_position if src and src.is_inside_tree() else p.facing
	return to.normalized() if to.length_squared() > 1.0 or src == null else p.facing


## 패로 최대가 늘면 늘어난 만큼 바로 채운다.
func _sync() -> void:
	var c := cap()
	if c > _cap:
		left += c - _cap
	_cap = c
	left = mini(left, _cap)


func _process(_delta: float) -> void:
	_sync()
