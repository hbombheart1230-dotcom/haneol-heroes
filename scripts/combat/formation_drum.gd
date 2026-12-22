class_name FormationDrum
extends RefCounted
## 대형을 북 마지막 박자에 맞춤 (FormationData.on_drum, TroopLinkData '나', 설계 12-13 "북에 맞춰 철포 줄이 쏨"): FormationBrain이 겨눔 차례에 holds로 묻는다.
## 제 주기(장전 → 걷기 → 멈춤)를 다 채운 뒤에만 박자를 기다리므로 쏘는 간격은 제 박자보다 짧아지지 않는다. 예고·탄 수·피해 그대로.
## 북이 끊기면(기절·얼음·쓰러짐) 제 박자로: 기다리던 차례는 버리고 장전부터 (끊은 순간 바로 쏘지 않는다). 북이 다시 끝까지 치면 다시 맞춘다.

var _v: DrumVolley = null
## 지금 북에 맞추는 중 (북잡이가 지워져 _v가 풀려도 끊김을 한 번 보이게 따로 둔다).
var _on := false
var _entered := 0.0
var _open := false
## 한 번이라도 북에 맞췄다: 이 줄은 스스로 북소리를 내지 않는다 (같은 북소리가 두 곳에서 나던 것).
var _was := false
## 박자를 기다리는 중: 그동안에도 대형 가운데가 제 거리(stop_range)까지 영웅을 따라온다 (FormationMove — 서서 기다리다 화면 밖에 남아 차례를 날리던 것, 12-22 잼).
var waiting := false
## 맞아 멈춤(짧은 얼음)으로는 줄이 흐트러지지 않는다. 이보다 길게 얼면 끊김(초).
const FREEZE_CUT := 0.3


func enter() -> void:
	_entered = EnemyAttack.now_sec()
	_open = false
	waiting = false


## 매 틱: 맞추던 북이 끊겼으면 흐트러짐을 보이고, 기다리던 겨눔이면 true (이번 차례를 버린다).
func broke(b: FormationBrain) -> bool:
	if not _on or (is_instance_valid(_v) and _usable(_v, b)):
		return false
	_on = false
	waiting = false
	_v = null
	_scatter(b)
	return b.cycle.phase == FormationCycle.Phase.AIM and not _open


## 겨눔을 북 때문에 미뤄야 하면 true.
func holds(b: FormationBrain) -> bool:
	if not b.data.on_drum or not TroopLink.line_on_beat() or _open:
		return false
	if not _on:
		_v = _find(b)
		if _v == null:
			return false
		_on = true
		_was = true
	if _v.struck_at >= _entered or EnemyAttack.now_sec() - _entered >= _v.data.solo_after:  # 박자가 왔거나 너무 오래 못 받음 (박자 정예와 같은 받침)
		_open = true
		waiting = false
		return false
	waiting = true
	return true


func mutes() -> bool:
	return _was


## 박자에 겨눔을 시작한 구성원들: 첫 무리의 셋에게만 깃이 날아가고 나머지·뒤 무리는 받음만.
func aimed(list: Array, fly := 3) -> void:
	if not _on or not is_instance_valid(_v) or EnemyAttack.now_sec() - _v.struck_at > 3.0:
		return
	for i in list.size():
		TroopLink.received(_v, list[i], i < fly, false)  # 줄의 끊김은 _scatter가 따로


func _scatter(b: FormationBrain) -> void:
	for e: Enemy in b.alive():
		if e.attack and e.attack.state == EnemyAttack.State.READY:
			EnemySprite.show_pose(e, &"hit", 0.35)
	var l := TroopLinkLayer.of(b.spawner)
	if l:
		for e: Enemy in b.alive():
			l.add(TroopLinkLayer.Kind.BREAK, e, e)


static func _find(b: FormationBrain) -> DrumVolley:
	if b.spawner == null or not b.spawner.is_inside_tree():
		return null
	for n in b.spawner.get_tree().get_nodes_in_group(DrumVolley.GROUP):
		if _usable(n as DrumVolley, b):
			return n
	return null


static func _usable(v: DrumVolley, b: FormationBrain) -> bool:
	return v != null and v.data != null and is_instance_valid(v.drummer) and not v.drummer.health.is_dead() \
			and not v.drummer.is_stunned() and v.drummer._freeze_left <= FREEZE_CUT \
			and v.drummer.global_position.distance_to(b.anchor) <= v.data.radius
