class_name TouchLog
extends Node
## 손가락 기록 (손맛 연구 12-23, 시험판만): 전투 중 누름·끌기·뗌마다 시각·자리·프레임 시간·판정·까닭을 고리 버퍼에 담았다가
## 판이 끝나거나 앱이 뒤로 가거나 설정을 열 때 user://touchlog/run_<날짜시각>.csv로 쓴다 (최근 40개·폴더 10MB, LogPrune).
## 어디에도 보내지 않는다. 개인정보 없음 (손가락 자리와 기기 이름·화면 크기뿐). 읽기만 한다 (판정은 같음).
## 켜지는 조건·폰에서 꺼내는 길은 HitRecordLog와 같다: 설정 '기록 보내기'(FrameLogShare)에 함께 묶이거나
## adb exec-out run-as com.haneol.heroes cat files/touchlog/<파일>.
## 끝에 의심 줄(# 놓침 …)을 스스로 찾아 붙인다 (TouchLogScan).

const DIR := "user://touchlog"
## 고리 버퍼 줄 수 (60Hz로 계속 끌어도 2분, 약 500KB).
const MAX_ROWS := 8000
const COLUMNS := "ms,frame_ms,ev,id,x,y,state,verdict,dist,speed,need,prev,dash,hold,sense,ch,cd,hero"
## 누름·뗌·취소 줄(d·u·c)에만 더 붙는 다섯 칸 (12-26 '모으기가 안 된 까닭'): 이번 누름에 걸린 모으기 시작 시간(초, 빈칸 = 손짓 누름이 아님·이미 걷기로 바뀜·화면이나 단추가 가져감),
## 설정 '기 모으기 시작' 단계(0부터), 찬 내닫기 칸, 모으기 쿨 남은 초, 영웅 상태(쓰러짐·삼킴·날림·맞음, 없으면 -).
## 모두 그 이벤트를 다루기 전 값이고 누름 줄의 시작 시간만 다룬 뒤 값이다 (떼면서 나간 모으기·내닫기가 쿨과 칸을 바꾸기 전). 끌기·고르기 줄은 예전처럼 13칸.
const PRESS_FORMAT := ",%s,%d,%d,%.2f,%s"

static var dir := DIR

## [시각 ms, 앞 프레임부터 지난 ms, 종류 d/m/u/c, 손가락, x, y, 상태, 판정, 거리, 속도, 필요 속도, 직전 속도, 내닫기 나감/막힘] + 누름·뗌 줄은 PRESS_FORMAT 다섯 칸
var rows: Array = []
var path := ""
var _at := 0
var _frame_ms := 0.0
var _dirty := false
var _main: Node
var _press: Array = []


## HitRecordLog.force(시뮬이 켠다)와 상관없이 headless에선 늘 꺼짐: 시뮬 판에 노드 하나도 더하지 않는다.
static func enabled() -> bool:
	return DisplayServer.get_name() != "headless" and HitRecordLog.enabled()


static func attach(m: Node) -> TouchLog:
	var tc := m.get_node_or_null("TouchController") as TouchController
	if tc == null or not enabled():
		return null
	var l := TouchLog.new()
	l.name = "TouchLog"
	l._main = m
	tc.touch_log = l
	m.add_child(l)
	return l


func _ready() -> void:
	_main.state.ended.connect(func(_r: GameState.Result) -> void: write.call_deferred())
	if _main.settings:
		_main.settings.opened.connect(write)


func _process(_delta: float) -> void:
	_frame_ms = Time.get_ticks_usec() / 1000.0


## 이벤트를 다루기 전에 TouchController가 부른다: 누름·뗌이면 다섯 칸을 떠 둔다 (끌기는 아무것도 안 함, 읽기만).
func before(event: InputEvent, tc: TouchController) -> void:
	_press = []
	if not event is InputEventScreenTouch:
		return
	var c := tc.skill_caster
	_press = [hold_of(c, (event as InputEventScreenTouch).index), GameSettings.charge_start,
		tc.player.dash.charges if tc.player and tc.player.dash else -1,
		c.cooldown_left(SkillCaster.Slot.CHARGE) if c else 0.0, hero_state(tc.player)]


## 그 손가락의 손짓 누름에 걸린 모으기 시작 시간 (없으면 빈 글).
static func hold_of(c: SkillCaster, index: int) -> String:
	return "%.3f" % c.input.threshold() if c and c.input.is_from(SkillInput.Source.GESTURE) and c.input.index == index else ""


static func hero_state(p: Player) -> String:
	if p == null:
		return "-"
	if p.is_dead():
		return "쓰러짐"
	if p.hinder.locked():
		return "삼킴"
	if p.knock.active():
		return "날림"
	return "맞음" if p.hurt_time_left() > 0.0 else "-"


## 이벤트를 다 처리한 뒤 TouchController가 부른다. check = 이번 이벤트에서 새로 난 판정 (없으면 빈 것), state = 손짓 상태 글자.
## caster = 누름 줄의 시작 시간을 읽을 곳 (누른 뒤에야 정해진다).
func note(event: InputEvent, time: float, state: String, check: Dictionary, caster: SkillCaster = null) -> void:
	var ms := time * 1000.0
	var row := [ms, ms - _frame_ms if _frame_ms > 0.0 else 0.0, "m", 0, 0.0, 0.0, state, check.get("result", ""),
		check.get("dist", 0.0), check.get("speed", 0.0), check.get("need", 0.0), check.get("prev", 0.0), check.get("dash", "")]
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		row[2] = "d" if t.pressed else ("c" if t.canceled else "u")
		row[3] = t.index
		row[4] = t.position.x
		row[5] = t.position.y
		if not _press.is_empty():
			if t.pressed:
				_press[0] = hold_of(caster, t.index)
			row.append_array(_press)
			_press = []
	elif event is InputEventScreenDrag:
		var g := event as InputEventScreenDrag
		row[3] = g.index
		row[4] = g.position.x
		row[5] = g.position.y
	else:
		return
	_push(row)


## 톡으로 적을 골랐다 (TapTarget, 그 뗌 줄 바로 앞): ev p, 손가락 -1 (튕김 의심 찾기가 읽지 않게), 상태 = 새적/같은적, 판정 = 적 id,
## dist = 앞 탭에서 옮긴 px, need = 등급. 우연히 고른 것 세기: tools/perf/tap_pick_count.py.
func note_pick(at: Vector2, time: float, what: Dictionary) -> void:
	_push([time * 1000.0, 0.0, "p", -1, at.x, at.y, "같은적" if what.get("same", false) else "새적", what.get("id", ""),
		what.get("moved", 0.0), 0.0, float(what.get("rank", 0)), 0.0, ""])


func _push(row: Array) -> void:
	if rows.size() < MAX_ROWS:
		rows.append(row)
	else:
		rows[_at] = row
		_at = (_at + 1) % MAX_ROWS
	_dirty = true


## 오래된 것부터.
func ordered() -> Array:
	return rows.slice(_at) + rows.slice(0, _at)


func header() -> String:
	var vis := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2.ZERO
	var win := DisplayServer.window_get_size()
	return "# device=%s window=%dx%d view=%dx%d unit=%.2f dpi=%d hz=%.0f dash_sense=%d charge_start=%d rows=%d" % [OS.get_model_name(), win.x, win.y,
		vis.x, vis.y, TouchUnit.of(vis), DisplayServer.screen_get_dpi(), DisplayServer.screen_get_refresh_rate(),
		GameSettings.dash_sense, GameSettings.charge_start, rows.size()] + " " + BuildStamp.text() + RunKind.text(_main)


func write() -> void:
	if not _dirty or rows.is_empty():
		return
	if path == "":
		DirAccess.make_dir_recursive_absolute(dir)
		path = "%s/run_%s_%d.csv" % [dir, Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec()]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	var all := ordered()
	f.store_line(header())
	for s in TouchLogScan.find(all):
		f.store_line("# " + s)
	f.store_line(COLUMNS)
	for r: Array in all:
		f.store_line("%.1f,%.1f,%s,%d,%.1f,%.1f,%s,%s,%.0f,%.0f,%.0f,%.0f,%s" % r.slice(0, 13) + (PRESS_FORMAT % r.slice(13) if r.size() > 13 else ""))
	f.close()
	_dirty = false
	_prune()


static func _prune() -> void:
	LogPrune.prune(dir)  # 최근 40개·폴더 10MB 안 (12-25: 열 판 한도가 사용자의 판을 지웠다)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			write()
