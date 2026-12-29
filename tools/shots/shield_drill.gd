extends SceneTree
## 방패 벽을 차례로 보는 짧은 영상 (12-29): 방패병 넷과 졸병 둘만. 평타만 4초 → 4타 기술 한 번 → 옆으로 돌아 치기.
## -- <출력> <무대> <방패병 id> <졸병 id> <영웅>   30틀로 <출력>/f_000.jpg. 막힌 타·무너짐이 언제였는지 찍는다 (영상의 초).

const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_drill_%d.cfg" % OS.get_process_id()
	seed(11)
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[4]), 11)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	var c := p.get_node("SkillCaster") as SkillCaster
	p.health.max = 99999
	sp.active = false
	for x in get_nodes_in_group(Enemy.GROUP):
		x.queue_free()
	for i in 330:  # 무대·물결 알림 띠가 걷힌 뒤에
		await process_frame
	for i in 4:
		sp.spawn_at(load("res://data/enemies/%s.tres" % a[2]), p.global_position + Vector2(-84 + 56 * i, -420))
	for x: float in [-40.0, 40.0]:
		sp.spawn_at(load("res://data/enemies/%s.tres" % a[3]), p.global_position + Vector2(x, -520))
	var met := -1  # 벽과 맞닿은 틀
	var were := {}
	for n in 900:
		await process_frame
		p.health.current = p.health.max
		if main.is_choosing():
			main.seal_choice.pick(0)
		for s: int in SLOTS:
			c._cd[s] = 99.0
		var shields := get_nodes_in_group(Enemy.GROUP).filter(func(x: Enemy) -> bool: return ShieldGrunt.active(x) and not x.health.is_dead())
		for s: Enemy in shields:
			var down := ShieldGrunt.is_down(s, EnemyAttack.now_sec())
			if down and not were.get(s, false):
				print("DR fall %.2f (contact %.2f)" % [n / 60.0, met / 60.0])
			were[s] = down
		var wall: ShieldBand = null
		for b: ShieldBand in ShieldBand.of.values():
			wall = b if b.wall and not b.shields.is_empty() else wall
		var go := Vector2.ZERO
		if wall:
			var near := wall.shields[0]
			if n % 15 == 0:
				var xs := wall.shields.map(func(s: Enemy) -> int: return roundi((s.global_position - wall.at).dot(wall.front.orthogonal())))
				print("DR line %.2f %s hero %d" % [n / 60.0, xs, roundi((p.global_position - wall.at).dot(wall.front))])
			for s in wall.shields:
				near = s if s.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position) else near
			var off := near.global_position - p.global_position
			if met < 0 and off.length() < 115.0:
				met = n
			if met >= 0 and n == met + 240:
				p.facing = off.normalized()
				c.reset_cooldown(SkillCaster.Slot.TAP)
				c.cast(SkillCaster.Slot.TAP, 0.0)
				print("DR kinds left %d" % wall.shields.size())
				print("DR skill %.2f" % (n / 60.0))
			if met >= 0 and n > met + 420:  # 오른쪽 끝을 돌아 뒤로
				var end := wall.shields[0]
				for s in wall.shields:
					end = s if s.global_position.x > end.global_position.x else end
				var to := end.global_position + Vector2(95.0, 0.0) - wall.front * 45.0 - p.global_position
				go = to.normalized() if to.length() > 14.0 else Vector2.ZERO
			elif off.length() > 100.0 and n > 90:
				go = off.normalized()
		p.set_move_input(go)
		if n % 2 == 0:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [a[0], n / 2], 0.85)
		if met >= 0 and n > met + 720:
			break
	print("DR done contact %.2f" % (met / 60.0))
	quit()
