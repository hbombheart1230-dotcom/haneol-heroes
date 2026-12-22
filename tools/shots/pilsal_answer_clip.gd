extends "res://tools/sim/pilsal_accident.gd"
## 필살 답 영상 (12-22): 한 대장의 큰 필살 하나를 정한 손(know = 답을 아는 손, mash = 붙어 패기만)으로. 도구 pilsal_accident와 같은 판·같은 손.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/pilsal_answer_clip.gd -- <out 폴더> <전장 id> <영웅 id> <know|mash>
## f_000.png + times.txt, 끝난 뒤 1.8초 더. 줄: ACLIP

var _out := ""
var _n := 0
var _times: FileAccess


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_times = FileAccess.open(_out + "/times.txt", FileAccess.WRITE)
	var got: Dictionary = await _scene(StringName(a[1]), StringName(a[2]), a[3], 1, 0, 1000)
	_times.close()
	print("ACLIP stage %s hero %s hand %s ok %s frames %d" % [a[1], a[2], a[3], got["ok"], _n])
	quit()


func _shot() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _n])
	_times.store_line("%d f" % roundi(_n * 1000.0 / 60.0))
	_n += 1


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	_filming = true
	var r: Dictionary = await super(main, e, p, c, hand)
	_filming = false
	for i in 108:
		p.set_move_input(Vector2.ZERO)
		p.health.current = p.health.max
		await _shot()
	return r


func _frame(armed: bool) -> void:
	if armed and _filming:
		await _shot()
	else:
		await process_frame


var _filming := false
