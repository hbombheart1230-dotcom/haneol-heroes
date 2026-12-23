extends "res://tools/shots/pilsal_answer_clip.gd"
## 조각 수(primitives)를 누가 그리나 (S20 필살 멈칫 12-23): 필살 장면을 찍는 대신, 틀마다 조각 수를 세고
## 뛰는 틀에서 판을 멈춘 채 노드를 하나씩 숨겨 줄어드는 만큼을 그 노드의 몫으로 적는다 (5천 넘으면 그 자식까지 내려간다).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/prim_probe.gd -- <out 폴더> <전장 id> <영웅 id> <know|mash|out>[~적 id+적 id…]
## ~ 뒤의 적들은 필살이 시작될 때 대장 곁에 함께 세운다 (S20의 북적이는 판처럼).
## 줄: PRIM t 틀 조각 그리기 · PROBE = 멈춰 나눈 표

const PP_STEP := 5000
const PROBES := 8

var _pp_seen: Array[int] = []
var _pp_last := -999
var _pp_done := 0
var _pp_top := 0


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	var i := 0
	for id in hand.get_slice("~", 1).split("+") if hand.contains("~") else PackedStringArray():
		(e.get_parent() as EnemySpawner).spawn_at(load("res://data/enemies/%s.tres" % id), e.global_position + Vector2.from_angle(i * 1.9) * 170.0)
		i += 1
	return await super(main, e, p, c, hand.get_slice("~", 0))


func _pp_prims() -> int:
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _shot() -> void:
	await RenderingServer.frame_post_draw
	_n += 1
	var p := _pp_prims()
	_pp_seen.append(p)
	if _n % 15 == 0:
		print("PRIM %d 조각 %d 그리기 %d" % [_n, p, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
	if _n < 5:
		return
	var sorted := _pp_seen.duplicate()
	sorted.sort()
	var mid: int = sorted[sorted.size() / 2]
	if _pp_done < PROBES and ((p > mid * 1.5 and p > _pp_top * 1.15) or (p > mid * 1.5 and _n - _pp_last > 90) or _n == 60):
		_pp_last = _n
		_pp_top = maxi(_pp_top, p)
		_pp_done += 1
		print("PROBE %d 조각 %d (가운뎃값 %d)" % [_n, p, mid])
		await _pp_split()


func _pp_split() -> void:
	paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("  멈춘 뒤 %d" % _pp_prims())
	await _pp_each(root, 1)
	paused = false


func _pp_each(n: Node, depth: int) -> void:
	for c in n.get_children(true):
		if not is_instance_valid(c):
			continue
		var cut := 0
		if c is CanvasItem or c is CanvasLayer:
			if not c.visible:
				continue
			var before := _pp_prims()
			c.visible = false
			await RenderingServer.frame_post_draw
			cut = before - _pp_prims()
			if is_instance_valid(c):
				c.visible = true
			await RenderingServer.frame_post_draw
		elif c is SubViewport:
			var mode: int = c.render_target_update_mode
			var before := _pp_prims()
			c.render_target_update_mode = SubViewport.UPDATE_DISABLED
			await RenderingServer.frame_post_draw
			cut = before - _pp_prims()
			c.render_target_update_mode = mode
			await RenderingServer.frame_post_draw
			if cut >= 1000:
				print("  %s%d  %s (3D 화면 %s)" % ["  ".repeat(depth), cut, c.get_parent().name, c.size])
			continue
		else:
			await _pp_each(c, depth)
			continue
		if cut >= PP_STEP:
			var s: Script = c.get_script()
			print("  %s%d  %s [%s] %s" % ["  ".repeat(depth), cut, c.name, c.get_class(), s.resource_path.get_file() if s else ""])
			await _pp_each(c, depth + 1)
