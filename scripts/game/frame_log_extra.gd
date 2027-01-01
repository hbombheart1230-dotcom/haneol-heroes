class_name FrameLogExtra
extends RefCounted
## 프레임 기록기(FrameLog) slow 줄 뒤쪽 칸: 스크립트냐·그리기냐·시스템이냐를 한 줄로 가르려고 (폴드 끊김 12-28).
## proc_ms·phys_ms는 이 틀을 직접 잰 값 (FrameLogProbe: 틀의 맨 처음~FrameLog 끝, 그 틀에 돈 물리 틱들의 합), rest_ms는 나머지
## (그리기·엔진·시스템). 엔진 모니터 TIME_PROCESS는 1초에 한 번 바뀌는 지난 1초 값이라 안 쓴다.
## 틀마다 하는 일은 우두머리 동작 이름 비교 하나뿐, 나머지 셈은 느린 틀에서만 (FrameLogBook.add가 info를 그때만 부른다).
## 그리기 CPU·GPU ms는 뷰포트 재기가 켜진
## 디버그 빌드에서만 나오고, 값이 없으면 빈칸.

## FrameLogBook.SLOW_COLUMNS 뒤쪽 칸과 같은 차례.
const COLUMNS := "boss_anim,boss_frame,anim_first,telegraphs,marks,skill,skill_ago,proc_ms,phys_ms,rest_ms,render_cpu_ms,render_gpu_ms,tex_mb,voices,hand,hand_ids,first_pics,vib_ago_ms,vib_n,snd_n,hz,view_ago_ms,view_n,java_ms,srv_ms"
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
var _hooked := false
## FrameLogProbe가 채운다 (마이크로초).
var frame_begin_us := 0
var tick_begin_us := 0
var phys_us := 0
## rest_ms 가운데 물리 엔진 몫 (물리 틱 끝 ~ 다음 틱·그리기 준비 앞): 나머지는 그리기·화면 넘기기 (40 폴드 멈칫).
var srv_us := 0
var srv_from := 0


func _init(m: Node) -> void:
	_main = m


## FrameLog._ready: 뷰포트 그리기 시간 재기를 켜고 영웅 기술 시작을 듣는다.
func start() -> void:
	_rid = _main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	for k in [FrameLogProbe.Kind.BEGIN, FrameLogProbe.Kind.END]:
		var p := FrameLogProbe.new()
		p.kind = k
		p.extra = self
		_main.add_child(p)
	_hook_skill()


## 기술 시작 듣기: 기록기가 켜질 때 아직 없으면 틀마다 다시 시도한다 (붙을 때까지).
func _hook_skill() -> void:
	var fb := Feedback.instance
	if fb and fb.skill_caster:
		_hooked = true
		if not fb.skill_caster.skill_started.is_connected(_on_skill):
			fb.skill_caster.skill_started.connect(_on_skill)


func _on_skill(slot: SkillCaster.Slot, d: SkillDef) -> void:
	_skill = String(d.id) if d and d.id != &"" else str(slot)
	_skill_at = Time.get_ticks_msec() / 1000.0


## 틀마다 (FrameLog._process): 우두머리 동작이 바뀌었는지만 본다.
func tick() -> void:
	if not _hooked:
		_hook_skill()
	if _boss == null or not is_instance_valid(_boss):
		_boss = null
		if Engine.get_process_frames() % 30 != 0:
			return
		_boss = _main.get_tree().get_first_node_in_group(Enemy.BOSS_GROUP) as Enemy
		if _boss == null:
			_anim = &""
			return
	var a := _boss.sprite.animation if _boss.sprite else &""
	if a == _anim:
		return
	_anim = a
	var key := "%s/%s" % [_boss.data.id if _boss.data else &"", a]
	if not _seen.has(key):
		_seen[key] = true
		_first_until = Time.get_ticks_msec() / 1000.0 + FIRST_WINDOW


## 물리 틱 하나가 막 끝났다 / 그다음 일이 막 시작했다.
func server(begins: bool) -> void:
	var now := Time.get_ticks_usec()
	if begins:
		srv_from = now
	elif srv_from > 0:
		srv_us += now - srv_from
		srv_from = 0


## 틀 끝(FrameLog._process 맨 끝): 다음 틀 몫을 비운다.
func reset() -> void:
	phys_us = 0
	srv_us = 0
	FrameLogTally.java_us = 0


## slow 줄 뒤쪽 칸 값들 (COLUMNS 차례). ms = 이 틀의 전체 길이.
func values(ms: float = 0.0) -> Array:
	var boss_ok := _boss != null and is_instance_valid(_boss)
	var proc := (Time.get_ticks_usec() - frame_begin_us) / 1000.0 if frame_begin_us > 0 else 0.0
	var phys := phys_us / 1000.0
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
		_anim, _boss.sprite.frame if boss_ok and _boss.sprite else -1,
		int(_first_until > now and _anim != &""),
		tele, marks, _skill, "%.1f" % (now - _skill_at) if _skill != "" else "",
		"%.1f" % proc, "%.1f" % phys, "%.1f" % maxf(0.0, ms - proc - phys),
		"%.1f" % cpu if cpu > 0.0 else "", "%.1f" % gpu if gpu > 0.0 else "",
		"%.0f" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		voices,
		_hand_kind(), _hand_ids(), "|".join(PickFirstDraw.drawn),
		FrameLogTally.vib_ago_ms(), FrameLogTally.vib_n, FrameLogTally.snd_n, "%.0f" % FrameLogTally.hz(),
		FrameLogTally.ago_ms(FrameLogTally.view_at_us), FrameLogTally.view_n, "%.1f" % (FrameLogTally.java_us / 1000.0),
		"%.1f" % (srv_us / 1000.0),
	]


## 떠 있는 패 손 종류 (보통·변형·짝패·큰 고르기), 없으면 빈 칸.
func _hand_kind() -> String:
	var sc: SealChoice = _main.seal_choice
	if sc == null or not sc.is_open():
		return ""
	if sc.choices.any(FormPairArt.is_form):
		return "변형"
	if sc.choices.any(FormPairArt.is_pair):
		return "짝패"
	return "큰고르기" if sc.major else "보통"


func _hand_ids() -> String:
	var sc: SealChoice = _main.seal_choice
	if sc == null or not sc.is_open():
		return ""
	var ids := PackedStringArray()
	for u in sc.choices:
		ids.append(String(u.id))
	return "|".join(ids)
