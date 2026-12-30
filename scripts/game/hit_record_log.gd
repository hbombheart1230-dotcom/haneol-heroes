class_name HitRecordLog
extends Node
## 맞은 기록 (18.1, 시험판만; 18.3 내닫기 줄 HitRecordDash·22.1 반격·패 줄 HitRecordEvent도 같은 파일, row 칸): 영웅이 맞을 때마다 한 줄 — 판 초·물결·피해·원인·친 적·공격 종류·예고(바닥·소리·길이)·
## 화면 안·가림·뒤쪽·영웅 상태·동시·경지 (칸은 HitRecord.COLUMNS). 판이 끝나거나 앱이 뒤로 가거나 장면이 바뀔 때
## user://hitlog/run_<날짜시각>.csv로 쓴다 (최근 40개·폴더 10MB, LogPrune). 개인정보는 없다. 읽기만 한다 (게임 동작 같음).
## 디버그 빌드에서만 켜진다 (FrameLog와 같은 조건: Play 출시 빌드·headless 시험은 꺼짐, force로 강제).
## 폰에서 꺼내기: adb exec-out run-as com.haneol.heroes ls files/hitlog  →  adb exec-out run-as com.haneol.heroes cat files/hitlog/<파일> > <파일>
## 설정 '기록 보내기'(FrameLogShare)에도 함께 묶인다. 맞은 순간 화면 표시(HitCue)는 12-15에 뺐다 (사용자 "맞은 거 표시하는 것도 이제 빼자").

signal recorded(h: Dictionary)

const DIR := "user://hitlog"

## 시험·도구용: 디버그 빌드·화면 조건과 상관없이 켠다.
static var force := false
static var dir := DIR

var record := HitRecord.new()
var lines: PackedStringArray = []
var path := ""
var result := "중간"
var now := 0.0
var _main: Node
var _dirty := false
## 이번 프레임 깎인 체력과 그 순간 남은 내닫기 [applied, ch] (맞기 처리는 체력을 깎은 다음에 원인을 적으므로 프레임 끝에
## 한꺼번에 기록 — 남은 내닫기는 그 사이 다시 찰 수 있어 맞은 순간 값을 담아 둔다).
var _pending: Array = []
## 이번 판 맞음 줄 수 (내닫기 줄만 있는 판은 파일을 안 쓴다: 최근 40개 자리를 짧은 판이 밀어내지 않게).
var _hits := 0
## 우두머리마다 필살 답 기억 (HitRecordAnswer.step).
var _answer_st := {}
var _heal: HitRecordHeal
## 체력·준 피해·끝난 까닭 줄 (12-28, 화면 있는 시험판만 — 시뮬에서는 null).
var more: HitRecordMore
## 자리 줄 (32): 몸·보이는 몸·화면·적이 튄 때.
var pos := HitRecordPos.new()


static func enabled() -> bool:
	return force or (OS.is_debug_build() and DisplayServer.get_name() != "headless")


## MainWiring이 판 상태(GameState)를 만든 뒤 부른다. 꺼져 있으면 아무것도 붙이지 않는다.
static func attach(m: Node) -> HitRecordLog:
	var pl := MetaRef.valid(m.player) as Player
	if not enabled() or pl == null or pl.health == null:
		return null
	var h := HitRecordLog.new()
	h.name = "HitRecordLog"
	h._main = m
	m.add_child(h)
	return h


func _ready() -> void:
	process_physics_priority = 1000
	process_priority = 1000  # 그 프레임 적의 움직임이 끝난 뒤에 본다
	var p: Player = _main.player
	p.health.damaged.connect(_on_damaged)
	p.dash_started.connect(_on_dash)
	p.late.forgiven.connect(_on_late)
	_heal = HitRecordHeal.new(_main, p, _on_heal)
	if HitRecordMore.enabled():
		more = HitRecordMore.new(_main)
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster
	if caster:
		caster.skill_cast.connect(_on_skill_cast)
	if _main.seal_choice:
		_main.seal_choice.chosen.connect(_on_card)
	_main.state.ended.connect(_on_ended)
	if _main.settings:  # 설정을 열면 지금 판까지 파일에 담아 둔다 ("기록 보내기")
		_main.settings.opened.connect(write)


func _process(delta: float) -> void:
	if _main.state == null or not _main.state.is_playing():
		return
	now += delta
	record.tick(_enemies(), _main.player, view_rect(), now)
	_poll_answers()
	_heal.poll()
	if more:
		_add_more(more.poll(now, _enemies()))
	var p := MetaRef.valid(_main.player) as Player
	if p and not _main.waiting_pick:
		_add_pos(pos.look(p, view_rect().get_center(), delta))


func _physics_process(_delta: float) -> void:
	var p := MetaRef.valid(_main.player) as Player
	if p and _main.state != null and _main.state.is_playing() and not _main.waiting_pick:  # 고르는 화면 뒤 첫 자리로 옮기는 것은 튄 것이 아니다
		_add_pos(pos.step(_main, p, _enemies(), view_rect))


## 자리 줄 (HitRecordPos). 구역 넘기 말고 튄 것이 있으면 맞음이 없던 판도 파일로 남긴다.
func _add_pos(rows: Array[Dictionary]) -> void:
	for h in rows:
		_hits += int(h["kind"] != "hop")
		_on_heal(h)


## 흐름 줄 (HitRecordMore). 물결 하나를 끝낸 판은 한 번도 안 맞았어도 파일로 남긴다.
func _add_more(rows: Array[Dictionary]) -> void:
	for h in rows:
		h["t"] = now
		h["lv"] = _main.progress.level if _main.progress else 0
		_hits += int(h["row"] == "dealt")
		lines.append(HitRecord.line(h))
		_dirty = true


func _enemies() -> Array:
	return get_tree().get_nodes_in_group(Enemy.GROUP)


## 화면에 보이는 세계 사각형.
func view_rect() -> Rect2:
	var vp := get_viewport()
	var cam := vp.get_camera_2d()
	var pl := MetaRef.valid(_main.player) as Player
	var c: Vector2 = cam.get_screen_center_position() if cam else (pl.global_position if pl else Vector2.ZERO)
	var half := vp.get_visible_rect().size * 0.5 / (cam.zoom if cam else Vector2.ONE)
	return Rect2(c - half, half * 2.0)


func _wave() -> String:
	if not get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).is_empty():
		return "boss"
	var sp: EnemySpawner = _main.spawner
	return "w%d" % (sp.waves.index + 1) if sp and sp.waves else "-"


## PlayerHurt.take는 health.damage 뒤에 hit_log.note를 하므로 (쓰러짐 화면 순서), 여기서 바로 읽으면 앞 맞음의 원인이다.
## 프레임 끝(call_deferred)에 읽는다. 한 프레임에 원인이 다른 맞음이 둘이면 둘 다 마지막 원인으로 적힌다 (드묾).
func _on_damaged(_e: Node, _t: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied <= 0:
		return
	if _pending.is_empty():
		_flush.call_deferred()
	var p: Player = MetaRef.valid(_main.player) as Player if is_instance_valid(_main) else null
	_pending.append([applied, p.dash.charges if p and p.dash else -1, HitRecord.real_cell()])


## 내닫기 줄 (HitRecordDash): 쓴 그 순간에 바로 적는다 (맞음 줄처럼 원인을 기다릴 것이 없음). 화면 꼬리표(recorded)는 안 냄.
func _on_dash(_dir: Vector2) -> void:
	if not is_instance_valid(_main) or _main.state == null or not _main.state.is_playing():
		return
	var p := MetaRef.valid(_main.player) as Player
	if p == null:
		return
	var lv: int = _main.progress.level if _main.progress else 0
	var h := HitRecordDash.row(p, now, _wave(), lv, _enemies())
	h["zone"] = pos.zone(_main)
	h["real"] = HitRecord.real_cell()
	lines.append(HitRecord.line(h))
	_dirty = true


## 반격 줄 / 패 줄 (HitRecordEvent): 내닫기 줄처럼 바로 적는다. 반격은 4영웅 공통 SkillCaster.skill_cast(COUNTER, 친 수) 한 길.
func _on_skill_cast(slot: SkillCaster.Slot, hits: int) -> void:
	if slot == SkillCaster.Slot.COUNTER:
		_add_event(func(p: Player, lv: int) -> Dictionary: return HitRecordEvent.counter_row(p, now, _wave(), lv, hits))


## 봐준 늦은 회피 줄 (HitRecordEvent.late_row). 맞음 줄이 없는 판도 파일로 남긴다.
func _on_late(info: Dictionary) -> void:
	_hits += 1
	_add_event(func(p: Player, lv: int) -> Dictionary: return HitRecordEvent.late_row(p, now, _wave(), lv, info))


## 필살 답 줄 (HitRecordAnswer): 우두머리의 답 상태를 읽기만 한다.
func _poll_answers() -> void:
	for n in get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.data == null:
			continue
		var evs := HitRecordAnswer.step(_answer_st.get_or_add(e.get_instance_id(), {}), HitRecordAnswer.snap_of(e), EnemyAttack.now_sec())
		for ev: Dictionary in evs:
			_add_event(func(p: Player, lv: int) -> Dictionary: return HitRecordEvent.answer_row(p, now, _wave(), lv, ev))


## 회복·막기 줄 (HitRecordHeal, 12-24).
func _on_heal(row: Dictionary) -> void:
	_add_event(func(p: Player, lv: int) -> Dictionary:
		row.merge({"t": now, "wave": _wave(), "lv": lv, "hero": String(p.hero.id) if p.hero else "-"})
		return row)


func _on_card(u: UpgradeDef, major: bool) -> void:
	_add_event(func(p: Player, lv: int) -> Dictionary: return HitRecordEvent.card_row(p, now, _wave(), lv, u, major))


func _add_event(make: Callable) -> void:
	if not is_instance_valid(_main) or _main.state == null or not _main.state.is_playing():
		return
	var p := MetaRef.valid(_main.player) as Player
	if p == null:
		return
	lines.append(HitRecord.line(make.call(p, _main.progress.level if _main.progress else 0)))
	_dirty = true


func _flush() -> void:
	var p: Player = _main.player if is_instance_valid(_main) else null
	if p == null or not is_instance_valid(p) or p.hit_log == null:
		_pending.clear()
		return
	var lv: int = _main.progress.level if _main.progress else 0
	for pa: Array in _pending:
		var h := record.hit(p, pa[0], p.hit_log.final_cause, MetaRef.valid(p.hit_log.src), now, _wave(), lv, view_rect(), _enemies(), pa[1])
		h["real"] = pa[2]
		_hits += 1
		if more:
			more.last_hit = h
		lines.append(HitRecord.line(h))
		_dirty = true
		recorded.emit(h)
	_pending.clear()


func header() -> PackedStringArray:
	var hero: HeroData = _main.player.hero if _main.player else null
	var rc: RunConfig = _main.run_config
	return PackedStringArray([
		"# hero=%s stage=%s difficulty=%d result=%s device=%s rec=%d toggles=%s" % [hero.id if hero else &"-",
			rc.stage.id if rc and rc.stage else &"-", rc.difficulty_level if rc else -1, result, OS.get_model_name(), HitRecord.VERSION, TestToggles.applied_summary] + " " + BuildStamp.text() + RunKind.text(_main),
		HitRecord.header(),
	])


## 지금까지를 파일로 (같은 판은 같은 파일에 덮어쓴다).
func write() -> void:
	if not _pending.is_empty():  # 앱이 뒤로·장면이 빠질 때 이번 프레임 맞음도
		_flush()
	if not _dirty or lines.is_empty() or _hits == 0:
		return
	if path == "":
		DirAccess.make_dir_recursive_absolute(dir)
		path = "%s/run_%s_%d.csv" % [dir, Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec()]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	var text := header() + lines
	if more:
		for h in more.tail(now):
			text.append(HitRecord.line(h))
	f.store_string("\n".join(text) + "\n")
	f.close()
	_dirty = false
	prune()


## 오래된 파일부터 지워 KEEP개만 남기되 크기 상한도 (LogPrune).
static func prune() -> void:
	LogPrune.prune(dir)  # 최근 40개·폴더 10MB 안 (12-25: 열 판 한도가 사용자의 판을 지웠다)


func _on_ended(r: GameState.Result) -> void:
	result = "이김" if r == GameState.Result.VICTORY else "짐"
	_dirty = true
	var p := MetaRef.valid(_main.player) as Player
	if p:
		var h := pos.last_row(p)
		h["t"] = now  # 물결 칸은 비운다: 끝에는 우두머리가 없어 앞 물결로 적히고, 읽는 도구가 물결 길이를 잘못 센다
		lines.append(HitRecord.line(h))
	if more:
		_add_more(more.flush(now))
	write.call_deferred()  # 마지막 맞음(_flush, 먼저 줄 섬)을 적은 뒤에


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			if more and what != NOTIFICATION_APPLICATION_PAUSED:
				if result == "중간":  # 판을 그만두고 나감: 앞서 저장한 파일도 끝 줄을 고쳐 쓴다
					more.quit = true
					_dirty = true
				DealtBy.on = false
			write()
