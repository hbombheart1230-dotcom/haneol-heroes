class_name FrameLogExtra
extends RefCounted
## 프레임 기록기(FrameLog) slow 줄 뒤쪽 칸: 스크립트냐·그리기냐·시스템이냐를 한 줄로 가르려고 (폴드 끊김 12-28).
## 틀마다 하는 일은 우두머리 동작 이름 비교 하나뿐, 나머지 셈은 느린 틀에서만 (FrameLogBook.add가 info를 그때만 부른다).
## 스크립트·물리 ms는 이번 틀 전의 마지막 값 (엔진 모니터는 끝난 틀을 보여 준다). 그리기 CPU·GPU ms는 뷰포트 재기가 켜진
## 디버그 빌드에서만 나오고, 값이 없으면 빈칸.

## FrameLogBook.SLOW_COLUMNS 뒤쪽 칸과 같은 차례.
const COLUMNS := "boss_anim,boss_frame,anim_first,telegraphs,marks,skill,skill_ago,proc_ms,phys_ms,render_cpu_ms,render_gpu_ms,tex_mb,voices"
## 이 동작이 이 판에서 처음 나온 뒤 이만큼(초) 안의 느린 틀을 '처음'으로 센다.
const FIRST_WINDOW := 1.0

var _main: Node
var _boss: Enemy
var _anim: StringName = &""
var _seen := {}
var _first_until := 0.0
var _skill := ""
var _skill_at := 0.0
var _rid := RID()


func _init(m: Node) -> void:
	_main = m


## FrameLog._ready: 뷰포트 그리기 시간 재기를 켜고 영웅 기술 시작을 듣는다.
func start() -> void:
	_rid = _main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	var fb := Feedback.instance
	if fb and fb.skill_caster and not fb.skill_caster.skill_started.is_connected(_on_skill):
		fb.skill_caster.skill_started.connect(_on_skill)


func _on_skill(slot: SkillCaster.Slot, d: SkillDef) -> void:
	_skill = String(d.id) if d and d.id != &"" else str(slot)
	_skill_at = Time.get_ticks_msec() / 1000.0


## 틀마다 (FrameLog._process): 우두머리 동작이 바뀌었는지만 본다.
func tick() -> void:
	if _boss == null or not is_instance_valid(_boss):
		_boss = null
		if Engine.get_process_frames() % 30 != 0:
			return
		var list := _main.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP)
		if list.is_empty():
			_anim = &""
			return
		_boss = list[0] as Enemy
	var a := _boss.sprite.animation if _boss.sprite else &""
	if a == _anim:
		return
	_anim = a
	var key := "%s/%s" % [_boss.data.id if _boss.data else &"", a]
	if not _seen.has(key):
		_seen[key] = true
		_first_until = Time.get_ticks_msec() / 1000.0 + FIRST_WINDOW


## slow 줄 뒤쪽 칸 값들 (COLUMNS 차례).
func values() -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	var tele := 0
	for e: Node in _main.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en and en.attack and en.attack.state == EnemyAttack.State.WINDUP:
			tele += 1
	var marks := 0
	if _main.spawner:
		for c in _main.spawner.get_children():
			if c is BossMark:
				marks += 1
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(_rid) if _rid.is_valid() else 0.0
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_rid) if _rid.is_valid() else 0.0
	var fb := Feedback.instance
	var voices := 0
	if fb:
		for p: AudioStreamPlayer in fb._players:
			voices += int(p.playing)
	return [
		_anim, _boss.sprite.frame if _boss != null and _boss.sprite else -1,
		int(_first_until > now and _anim != &""),
		tele, marks, _skill, "%.1f" % (now - _skill_at) if _skill != "" else "",
		"%.1f" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"%.1f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		"%.1f" % cpu if cpu > 0.0 else "", "%.1f" % gpu if gpu > 0.0 else "",
		"%.0f" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		voices,
	]
