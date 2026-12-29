extends SceneTree
## 기마 중장 움직임의 짜임 (37, 사용자 "덜 움직이다가 확 뛰게"): 진짜 판에서 말이 스스로 움직이는 것을 찍고 빠르기를 적는다.
## godot --path . --resolution 720x1680 --fixed-fps 60 -s res://tools/shots/rider_weight_clip.gd -- <out> <적 id+…> <초> [stage] [0~2] [still|dodge]
## 그림은 3틀마다 (20장/초). 줄: RW <틀> <적> v 빠르기 · gap 영웅까지 · 공격 상태 · 보는 쪽(도) · 그림 동작 | draws

## 일곱째 인자 "a_b" = 그 틀 사이는 매 틀 한 장 (g_%04d.jpg), "none" = 그림 없이 셈만 (긴 판). 겹친 틱은 RK <적> <상태> <상대> k 줄. 끝에 RO 줄: 선 기마가 다른 큰 몸과 그림이 겹친 몫 (DrawnApart 0.8 아래).
const EVERY := 3

var _n := 0
var _last := {}
var _stood := {}  ## id → [선 틱, 그중 겹친 틱, 가장 가까웠던 값]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	var scene := load("res://scenes/main.tscn") as PackedScene  # 쥐고 있는 동안 판 설정은 한 벌 (fg_rider_clip과 같은 길)
	if a.size() > 4:
		var first := scene.instantiate()
		first.run_config.difficulty_level = int(a[4])
		first.free()
	var main: Node = await ShotStage.open(self, StringName(a[3]) if a.size() > 3 else &"four_garrisons_1443", &"yi_sun_sin")
	var p := main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for n: String in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	p.health.max = 99999
	var spot := p.global_position
	var list: Array[Enemy] = []
	var ids := a[1].split("+")
	for i in ids.size():
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % ids[i]) as EnemyData, spot + Vector2.from_angle(-1.2 - 0.9 * i) * 520.0)
		e.ai_seed = 11 + i
		if e.data.is_elite or e.data.boss_feel:
			e.health.max = 999999
			e.health.current = 999999
		list.append(e)
		for x in (e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]):
			var q := x as EnemyAttackData
			print("RW data %s %s kind %d trig %.0f wind %.2f len %.0f time %.3f slide %.0f+%.0f rec %.2f/%.2f cool %.2f" % [ids[i], q.move_name, q.kind, q.trigger_range,
				q.windup, q.length, q.charge_time, q.slide_px, q.miss_overshoot, q.recovery, q.miss_recovery, q.cooldown])
	var dodge := a.size() > 5 and a[5] == "dodge"
	var side := 0.0
	for f in roundi(float(a[2]) * 60.0):
		p.health.current = 99999
		var runs := list.any(func(e: Enemy) -> bool: return is_instance_valid(e) and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_left() < 0.35)
		side = move_toward(side, 120.0 if dodge and runs else 0.0, 7.0)  # 예고 끝 무렵 옆으로 비켜선다
		if dodge:
			p.global_position = spot + Vector2(side, 0)
		await physics_frame
		await RenderingServer.frame_post_draw
		for i in list.size():
			_log(f, ids[i], list[i], p)
			_near(ids[i], list[i], list)
		if a.size() > 6 and a[6] == "none":
			continue
		if a.size() > 6 and f >= int(a[6].split("_")[0]) and f <= int(a[6].split("_")[1]):
			root.get_texture().get_image().save_jpg("%s/g_%04d.jpg" % [a[0], f], 0.86)
		if f % EVERY == 0:
			root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [a[0], f / EVERY], 0.86)
			_n += 1
	for id: String in _stood:
		print("RO %s stood %d over %d least %.2f" % ([id] + _stood[id]))
	print("RW done %d" % _n)
	quit()


func _near(id: String, e: Enemy, list: Array[Enemy]) -> void:
	if not is_instance_valid(e) or e.health.is_dead() or not id.contains("rider") or e.velocity.length() > 20.0 or e.is_charging():
		return
	var s: Array = _stood.get_or_add(id, [0, 0, 9.0])
	var k := 9.0
	var who := ""
	for o in list:
		if o != e and is_instance_valid(o) and not o.is_charging():
			var x := DrawnApart.apart(e.global_position - o.global_position, DrawnApart.body_of(e), DrawnApart.body_of(o))
			if x < k:
				k = x
				who = "%s %s" % [o.data.id, ["READY", "WINDUP", "RECOVER"][o.attack.state]]
	if k < 0.8:
		print("RK %s %s with %s %.2f" % [id, ["READY", "WINDUP", "RECOVER"][e.attack.state], who, k])
	s[0] += 1
	s[1] += int(k < 0.8)
	s[2] = minf(s[2], k)


func _log(f: int, id: String, e: Enemy, p: Player) -> void:
	if not is_instance_valid(e) or e.health.is_dead():
		return
	var key := e.get_instance_id()
	var at := e.global_position
	var v := (at - (_last.get(key, at) as Vector2)).length() * 60.0
	_last[key] = at
	var b := e.attack
	var face: Array = e.get_meta(EnemyMotion.FACE, [Vector2.ZERO, 0.0])
	print("RW %d %s v %.0f gap %.0f %s %s left %.2f cool %.2f face %.0f %s rate %.2f | %d" % [f, id, v, at.distance_to(p.global_position), ["READY", "WINDUP", "RECOVER"][b.state],
		b.data.move_tag if b.data.move_tag != &"" else StringName(str(b.data.kind)), maxf(b._timer, 0.0), b.cooldown_left(), rad_to_deg((face[0] as Vector2).angle()), e.sprite.animation,
		float(EnemySprite3D.rig_of(e).body_speed()) if EnemySprite3D.rig_of(e) else e.sprite.speed_scale,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
