class_name ReviveSwirl
extends Node2D
## 넋 일으키기 (EnemyAuraData.revive, 신라 무당): 오라 안에서 쓰러진 졸병 자리에 먹 소용돌이가 revive_time초 돌고
## 같은 졸병이 한 번 다시 선다. 영웅이 밟으면(revive_step_radius) 꺼진다. 무당이 쓰러지거나 기절·얼어붙으면 모두 꺼진다.
## 무리를 한 번에 지우는 성장(범위·수)에 맞선다 — 망령 판 설정과 같다 (gwanggaeto_2_3_mid_moves.md).

const GROUP := &"revive_swirls"
## 다시 선 졸병 표시 (두 번 일어서지 않게), 무당이 이 판에 일으킨 수.
const REVIVED := &"revived_once"
const COUNT := &"revive_count"

var owner_e: Enemy
var data: EnemyData
var player: Player
var time: float = 1.0
var step: float = 40.0
var _t: float = 0.0


## Enemy._on_died: 둘레 안 무당이 있으면 소용돌이 하나 (졸병만, 한 번만, 동시·합계 상한).
static func on_died(dead: Enemy) -> void:
	if dead.data == null or dead.data.is_elite or dead.data.is_boss or dead.data.boss_feel != null or dead.data.move_speed <= 0.0 			or dead.has_meta(REVIVED) or not dead.is_inside_tree():
		return
	for n in dead.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		var a := o.data.aura if o and o.data else null
		if a == null or not a.revive or o == dead or o.health.is_dead() or o.is_stunned() or o.is_frozen() or not MoveTier.allies(o):  # 넋 일으키기 = 아군과 합 (지옥부터)
			continue
		if o.global_position.distance_to(dead.global_position) > a.radius or int(o.get_meta(COUNT, 0)) >= a.revive_cap:
			continue
		if live_of(o) >= a.revive_live:
			continue
		var s := ReviveSwirl.new()
		s.owner_e = o
		s.data = dead.data
		s.player = MetaRef.valid(o.target) as Player
		s.time = a.revive_time
		s.step = a.revive_step_radius
		s.add_to_group(GROUP)
		o.get_parent().add_child(s)
		s.global_position = dead.global_position
		s.z_index = -1
		o.set_meta(COUNT, int(o.get_meta(COUNT, 0)) + 1)
		return


## 이 무당의 돌고 있는 소용돌이 수.
static func live_of(o: Enemy) -> int:
	var n := 0
	for c in o.get_tree().get_nodes_in_group(GROUP):
		if (c as ReviveSwirl).owner_e == o and not c.is_queued_for_deletion():
			n += 1
	return n


func _physics_process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(owner_e) or owner_e.health.is_dead() or owner_e.is_stunned() or owner_e.is_frozen():
		queue_free()
		return
	if player and is_instance_valid(player) and player.global_position.distance_to(global_position) <= step + player.body_radius:
		queue_free()  # 밟아 끔
		return
	queue_redraw()
	if _t >= time:
		var sp := get_parent() as EnemySpawner
		if sp and sp.active and not (player and is_instance_valid(player) and player.is_dead()):  # 판이 끝났으면 안 일어섬
			var e := sp.spawn_at(data, global_position)
			if e:
				e.set_meta(REVIVED, true)
		queue_free()


## 먹 소용돌이: 번짐 + 도는 붓 호 둘 (빨강 아님).
func _draw() -> void:
	var k := clampf(_t / maxf(time, 0.01), 0.0, 1.0)
	InkPaint.wash(self, Vector2.ZERO, step * (0.6 + 0.6 * k), Color(Ink.INK, 0.18 + 0.2 * k))
	for i in 2:
		var a0 := _t * 4.0 + PI * i
		InkPaint.arc(self, Vector2.ZERO, step * (0.5 + 0.5 * k), a0, a0 + PI * 0.8, 4.0, Color(Ink.INK, 0.5 + 0.3 * k))
