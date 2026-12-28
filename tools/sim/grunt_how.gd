class_name GruntHow
extends RefCounted
## 졸병이 어떻게 와서 쳤나 (메인 12-28 "제멋대로 친 것과 대형·협공으로 친 것"). 한 판에 [grunt-how] 줄 하나, 게임은 읽기만 (난수도 안 쓴다).
## how: line 대형 줄 (FormationBrain) · turn 차례가 되어 들어온 작은 무리 (GruntSquads) · wait 둘레에서 기다리는 무리인데 침 · alone 무리 밖.
## 한 줄 = [물결, 잃은 체력, 적, how, 까닭, 같은 줄·무리에서 함께 예고 중인 수]. 쏜 이가 이미 쓰러진 화살은 게임이 이름을 못 남겨 gone.

var rows: Array = []
var _p: Player


static func begin(p: Player) -> GruntHow:
	var t := GruntHow.new()
	t._p = p
	p.health.damaged.connect(t._on_damaged)
	return t


static func label(lined: bool, squad: bool, inside: bool) -> String:
	return "line" if lined else (("turn" if inside else "wait") if squad else "alone")


static func how(e: Enemy) -> String:
	var id: int = e.brain.id if e.brain else 0
	return label(e.formation != null, GruntSquads.squad_of(id) != null, GruntSquads.is_inside(id))


## 같은 대형·같은 무리에서 지금 예고 중인 다른 졸병 수.
static func partners(e: Enemy) -> int:
	var mine: Variant = GruntSquads.squad_of(e.brain.id) if e.brain else null
	var n := 0
	for o: Node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var m := o as Enemy
		if m == null or m == e or m.attack == null or m.attack.state != EnemyAttack.State.WINDUP:
			continue
		n += int((e.formation != null and m.formation == e.formation) or (mine != null and m.brain != null and GruntSquads.squad_of(m.brain.id) == mine))
	return n


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied <= 0:
		return
	var e := MetaRef.valid(HitLog.fresh()) as Enemy
	if e != null and (e.data.is_boss or CommanderMoves.tier_of(e) != CommanderMoves.Tier.NONE):
		return
	var sp := _p.get_parent().get_node_or_null("EnemySpawner") as EnemySpawner
	var wave := "boss" if not _p.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).is_empty() else ("w%d" % (sp.waves.index + 1) if sp and sp.waves else "-")
	var row := [wave, applied, String(e.data.id) if e else "-", how(e) if e else "gone", "", partners(e) if e else 0]
	rows.append(row)
	_cause.call_deferred(row)  # 까닭은 체력이 깎인 다음에 적힌다


func _cause(row: Array) -> void:
	if is_instance_valid(_p) and _p.hit_log:
		row[4] = String(_p.hit_log.final_cause)


func finish(label_: String, miss: float, sd: int) -> void:
	print("[grunt-how] %s miss %.2f seed %d %s" % [label_, miss, sd, JSON.stringify(rows)])
