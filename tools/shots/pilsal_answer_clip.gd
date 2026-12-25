extends "res://tools/sim/pilsal_accident.gd"
## 필살 답 영상 (12-22): 한 대장의 큰 필살 하나를 정한 손(know = 답을 아는 손, mash = 붙어 패기만)으로. 도구 pilsal_accident와 같은 판·같은 손.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/pilsal_answer_clip.gd -- <out 폴더> <전장 id> <영웅 id> <know|mash|out> [cut] [mode0|mode1|mode2]
## cut = 필살 칼이 시작되면 무력화 막대를 거의 채워 둔다: 손의 진짜 타격이 휘청을 내 필살이 끊기는 장면 (23.1 '필살이 끊겼다' 글).
## HH_CLIP_SMALL=1 = 답이 없는 작은 필살 · HH_CLIP_GUARD=1 = 막기 하나를 쥔 채 (막은 꼴) · times.txt 셋째 칸 = 그 틀의 그리기 수.
## f_000.png + times.txt, 끝난 뒤 1.8초 더 (HH_CLIP_TAIL = 프레임 수). 줄: ACLIP

var _folder := ""
var _n := 0
var _times: FileAccess


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_folder = a[0]
	DirAccess.make_dir_recursive_absolute(_folder)
	_times = FileAccess.open(_folder + "/times.txt", FileAccess.WRITE)
	var got: Dictionary = await _scene(StringName(a[1]), StringName(a[2]), a[3], 1, int(a[-1].trim_prefix("mode")) if a[-1].begins_with("mode") else 0, 1000)
	_times.close()
	print("ACLIP stage %s hero %s hand %s ok %s frames %d" % [a[1], a[2], a[3], got["ok"], _n])
	quit()


func _shot() -> void:
	HeroHitFlash.fake_ms = roundi(_n * 1000.0 / 60.0)  # 흰 실루엣은 찍힌 틀의 시각으로 (러너가 느려도)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_folder, _n])
	var locked := is_instance_valid(_boss) and _boss.has_meta(PilsalRange.LOCKED)
	if _was_locked and not locked:
		print("ACLIP-STRIKE %d" % _n)
	_was_locked = locked
	_times.store_line("%d f %d" % [roundi(_n * 1000.0 / 60.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if _n % 15 == 0:
		print("ACLIP draws %d %d" % [_n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_n += 1


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	_filming = true
	var d := BossPilsalAnswer.data_of(e)
	var slack := float(_env("HH_CLIP_WINDOW", "1"))  # 러너는 반 빠르기로 찍혀 손이 늦다: 답 창을 이만큼 늘려 찍는다 (영상만)
	if d and slack != 1.0:
		d.time *= slack
		for i in d.time_by_level.size():
			d.time_by_level[i] *= slack
	_boss = e
	_hero = p
	if _env("HH_CLIP_SMALL", "0") == "1":
		_nth = 1
	var r: Dictionary = await super(main, e, p, c, hand)
	_filming = false
	for i in int(_env("HH_CLIP_TAIL", "108")):
		p.set_move_input(Vector2.ZERO)
		p.health.current = p.health.max
		await _shot()
	return r


func _frame(armed: bool) -> void:
	if armed and is_instance_valid(_hero) and _env("HH_CLIP_GUARD", "0") == "1" and is_instance_valid(_boss) and _boss.has_meta(PilsalRange.LOCKED) and not _given:
		PlayerGuard.add_bonus(_hero, 1)
		_given = true
	if armed and _filming and OS.get_cmdline_user_args().size() > 4 and is_instance_valid(_boss):
		var bb := BossBigBeat.of(_boss)
		if bb and bb.state == BossBigBeat.State.RUN and bb._started and bb.run_t > 0.6:
			_boss.poise.gauge = maxf(_boss.poise.gauge, _boss.poise.gauge_max * 0.98)
	if armed and _filming:
		await _shot()
	else:
		await process_frame


var _filming := false


## HH_CLIP_STAND=1: 범위가 굳으면 그 자리에 서서 맞는다 (맞은 꼴 · 막은 꼴). 2: 내내 서 있는다 (패다가 휘청을 내 필살을 끊지 않게).
## 3: 치지 않고 좌우로 서성이다 (가만히 있는 답을 못 풀게) 굳으면 서서 맞는다. 무력화 막대도 비워 필살이 끊기지 않게.
func _play(e: Enemy, p: Player, c: SkillCaster, hand: String, f: int) -> void:
	if _env("HH_CLIP_STAND", "0") == "3":
		e.poise.gauge = 0.0
		p.set_move_input(Vector2.ZERO if e.has_meta(PilsalRange.LOCKED) else Vector2(1.0 if f % 60 < 30 else -1.0, 0))
		return
	if _env("HH_CLIP_STAND", "0") == "2" or (_env("HH_CLIP_STAND", "0") == "1" and e.has_meta(PilsalRange.LOCKED)):
		p.set_move_input(Vector2.ZERO)
		return
	super(e, p, c, hand, f)


var _boss: Enemy
var _hero: Player
var _was_locked := false
var _given := false
