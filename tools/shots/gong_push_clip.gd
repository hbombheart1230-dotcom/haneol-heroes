extends "res://tools/sim/pilsal_accident.gd"
## 오시와케 징 울림 물결 영상 (12-23): 곁(110px)에서 징을 맞고 밀려난 뒤 — 첫째 판은 가만히, 둘째 판은 고리 예고 0.35초 뒤 바깥으로 내닫기.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/gong_push_clip.gd -- <out 폴더> <영웅 id>
## f_000.png + times.txt. 줄: GONG (밀린 거리 · 고리에 맞았나)

const NAME := "징 울림 물결"

var _out_dir := ""
var _n := 0
var _times: FileAccess


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_times = FileAccess.open(_out_dir + "/times.txt", FileAccess.WRITE)
	await _scene(&"silla_relief_400", StringName(a[1]), "stand", 2, 0, 1000)
	_times.close()
	print("GONG frames %d" % _n)
	quit()


func _shot() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out_dir, _n])
	_times.store_line("%d f" % roundi(_n * 1000.0 / 60.0))
	_n += 1


func _one(_main: Node, e: Enemy, p: Player, _c: SkillCaster, _hand: String) -> Dictionary:
	var dash := _n > 0
	var g: EnemyAttackData = null
	for x in e.attack.patterns:
		if x.move_name == NAME:
			g = x
	if g == null:
		print("GONG 기술 없음")
		return {}
	p.set_move_input(Vector2.ZERO)
	for i in 600:  # 하던 공격이 끝난 뒤 징만
		if e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining() and not e.is_stunned():
			break
		await process_frame
	e.attack.set_patterns([g])
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	for x in e.get_parent().get_children():  # 졸병에 안 맞게
		if x is Enemy and x != e:
			x.queue_free()
	p.global_position = e.global_position + Vector2(0, 110)
	var from := 110.0
	var pushed := 0.0
	var ring := 0
	var hp := 0
	var ring_at := INF
	var went := false
	for i in 420:
		if not is_instance_valid(e) or p.is_dead():
			break
		if e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining() and ring == 0:
			p.global_position = e.global_position + Vector2(0, 110)
		if e.attack.data == g.follow_up and e.attack.state == EnemyAttack.State.WINDUP:
			ring += 1
			if ring == 1:
				ring_at = EnemyAttack.now_sec()
				hp = p.health.current
				pushed = p.global_position.distance_to(e.global_position) - from
			if dash and not went and EnemyAttack.now_sec() - ring_at >= 0.35:
				went = true
				p.request_dash((p.global_position - e.global_position).normalized())
		await _shot()
		if ring > 0 and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			break
	print("GONG hero %s 내닫기 %s 밀림 %.0f 고리 맞음 %s" % [p.hero.id, dash, pushed, p.health.current < hp])
	return {"ok": true, "at": 0.0}
