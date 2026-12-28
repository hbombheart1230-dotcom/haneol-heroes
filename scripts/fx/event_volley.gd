class_name EventVolley
extends Node
## 줄 전장 사건에서 정말 날아와 꽂히는 화살 (BattleEventData.volley, 36): 맞기 BossHitExtra.LEAD초 전부터 영웅 곁이 먼저 떨어져, 치는 틀에 띠 전체에 꽂혀 있다.
## 사건 자료에 flare가 있으면 꽂힌 자리마다 작은 불. 자리·때·판정은 사건 것을 읽기만 한다. 시뮬에는 없음. 그리기: 화살 한 번 + 불 한 번.

const FLARE := 0.9  ## 꽂힌 자리 불의 반지름 ÷ 줄 반폭

var ev: BattleEvent
var _at := PackedVector2Array()
var _late := PackedFloat32Array()
var _drops: Array = []  # [노드, 표]


static func make(e: BattleEvent) -> EventVolley:
	if e.data.volley == null or GameTime.clock.is_valid():
		return null
	var n := EventVolley.new()
	n.ev = e
	return n


## 화살 뭉치가 꽂힐 자리들 (순수): 띠 전체에 고르게, 하나의 반지름은 줄 반폭.
static func places(d: BattleEventData, center: Vector2, angle: float) -> PackedVector2Array:
	return BossHitFx.along(center, Vector2.from_angle(angle), d.length, d.half_width * 2.0)


func begin() -> void:
	drop_back()
	_at = PackedVector2Array()
	for s in ev.spots:
		_at.append_array(places(ev.data, s, ev.angle))
	var p := ev.host.player if ev.host else null
	_late = BossHitExtra.waits(_at, p.global_position if p and is_instance_valid(p) else ev.spots[0])


func _process(_delta: float) -> void:
	if _at.is_empty():
		return
	if not ev.clock.warning():  # 치지 않고 접혔다
		drop_back()
		return
	var left := ev.clock.warn
	if not _drops.is_empty() or left > BossHitExtra.LEAD:
		return
	var n := BossHitFx.seat(ev.data.volley)
	if n == null:
		return
	for i in _at.size():
		_drops.append([n, n.drop_early(_at[i], ev.data.half_width, BossHitExtra.LEAD - left - _late[i])])


func _exit_tree() -> void:  # 구역을 옮기며 사건이 치워지면 떨어지던 화살도 거둔다
	drop_back()


func strike() -> void:
	for i in _at.size():
		BossHitFx.play(ev.data.volley, _at[i], ev.data.half_width, 0.0, null, _late[i])
	if ev.data.flare and ev.host:
		var view := ev.host.view_rect().grow(40.0)
		var seen := PackedVector2Array()
		for q in _at:
			if view.has_point(q):
				seen.append(q)
		StageFlareFx.play(ev.data.flare, seen, ev.data.half_width * FLARE)
	drop_back()


## 맞지 않은 화살을 거둔다.
func drop_back() -> void:
	BossHitExtra.take_back(_drops)
	_at = PackedVector2Array()
