class_name StoreMarks
extends RefCounted
## 스토어 촬영(store_ap.gd)이 칸마다 적는 표: 누가 화면 어디에 있나 (0~1), 방금 피했나, 방금 무슨 기술이 나갔나, 예고가 몇 개 떠 있나.
## 이 표로 store_pick.py가 장면마다 볼 만한 칸을 추려 준다 (고르는 것은 사람 눈). 게임은 읽기만 한다.

const HEAD := "i,elapsed,on_screen,kills,boss_dist,boss_hp,hero_x,hero_y,boss_x,boss_y,ally_x,ally_y,since_evade,since_skill,slot,tells,boss_state"

var _player: Player
var _evade_f := -100000
var _skill_f := -100000
var _slot := 0


## 판이 서면 한 번 (피함·기술 신호).
func watch(p: Player, c: SkillCaster) -> void:
	if p == null or p == _player:
		return
	_player = p
	p.evaded.connect(func() -> void: _evade_f = Engine.get_physics_frames())
	if c:
		c.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void:
			_skill_f = Engine.get_physics_frames()
			_slot = int(s))


func row(i: int, m: Node, root: Window, boss: Enemy, on_screen: int) -> String:
	var p: Player = m.player
	var ally: Node2D = null
	for a in m.get_tree().get_nodes_in_group(AllyHero.GROUP):
		if a is AllyHero and (a as AllyHero).body:
			ally = (a as AllyHero).body
	var tells := 0
	for e in m.spawner.get_children():
		if e is Enemy and (e as Enemy).attack and (e as Enemy).attack.state == EnemyAttack.State.WINDUP:
			tells += 1
	var h := _at(p, root)
	var b := _at(boss, root)
	var a := _at(ally, root)
	return "%d,%.2f,%d,%d,%.0f,%.2f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.2f,%.2f,%d,%d,%d" % [i, m.state.elapsed, on_screen, m.state.kills,
		p.global_position.distance_to(boss.global_position) if boss else -1.0, float(boss.health.current) / boss.health.max if boss else -1.0,
		h.x, h.y, b.x, b.y, a.x, a.y, _since(_evade_f), _since(_skill_f), _slot, tells, int(boss.attack.state) if boss and boss.attack else -1]


func _since(f: int) -> float:
	return minf((Engine.get_physics_frames() - f) / 60.0, 99.0)


## 발 자리의 화면 몫 (없으면 -1).
static func _at(n: Node2D, root: Window) -> Vector2:
	if n == null or not is_instance_valid(n):
		return Vector2(-1.0, -1.0)
	return root.get_canvas_transform() * n.global_position / root.get_visible_rect().size
