extends SceneTree
## 싸움 흐름 훑기 (12-24, fix/fight-bugs-29): 진짜 main.tscn에서 '대장 바로'로 열두 대장을 하나씩 열어
##  walk  : 영웅을 안 죽게 두고 체력을 조금씩 내리며 오래 싸움 → 대장이 공격을 멈춘 가장 긴 틈·걸을 곳 밖·나온 자리.
##  windup·answer·floor·calls : 광폭 뒤 그 순간(예고 중 · 필살 답 창 · 디버프 바닥/끌기 · 부르기 줄)에 대장을 쓰러뜨림 → 승리까지 남는 것.
##  hero  : 필살 답 창(없으면 예고) 중에 영웅이 쓰러짐 → 결과 화면.
## 판 사이는 게임의 "다시 하기" 길 그대로라, 새 판 시작 때의 static 값을 첫 판과 견준다 ([sweep-static]).
## env: HH_SWEEP_STAGES (. 로 나눈 전장 번호 0~11, 기본 모두), HH_SWEEP_CASES (. 로 나눈 때 이름, 기본 모두), HH_SWEEP_MODE (normal·hard·hell), HH_SWEEP_AWAY=1 (다른 영웅으로, 함께 싸우기+아군 지원을 함께).

const MAIN := "res://scenes/main.tscn"
const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "noryang_1598",
	"yodong_402", "silla_relief_400", "tsushima_1419", "four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]
const OWNER := {"순신": "yi_sun_sin", "광개토": "gwanggaeto", "세종": "sejong", "사임당": "shin_saimdang"}
const CASES := ["walk", "windup", "answer", "floor", "calls", "hero"]
const K := 4
const BIG_HP := 1000000

var _mode := "normal"
var _away := false
var _bad := 0
var _base := {}  # 첫 판의 static 값
var _vars: Array = []  # [경로, 이름]
var _seen := {}


func _initialize() -> void:
	Engine.physics_ticks_per_second = 60 * K
	Engine.max_physics_steps_per_frame = 8 * K
	Engine.max_fps = 0
	root.size = Vector2i(720, 1280)
	_run()


func _say(ok: bool, what: String) -> void:
	print(("[sweep] ok " if ok else "[sweep] BAD ") + what)
	_bad += 0 if ok else 1


func _ticks(n: int) -> void:
	for i in n: await physics_frame


func _run() -> void:
	_mode = OS.get_environment("HH_SWEEP_MODE") if OS.get_environment("HH_SWEEP_MODE") != "" else "normal"
	_away = OS.get_environment("HH_SWEEP_AWAY") == "1"
	var pick: Array = range(STAGES.size())
	if OS.get_environment("HH_SWEEP_STAGES") != "":
		pick = Array(OS.get_environment("HH_SWEEP_STAGES").split(".", false)).map(func(x: String) -> int: return int(x))
	_find_statics("res://scripts")
	print("[sweep] static %d개, 전장 %s, 난이도 %s, 원정 %s" % [_vars.size(), str(pick), _mode, _away])
	for i: int in pick:
		await _stage(STAGES[i])
	print("[sweep] done bad=%d" % _bad)
	if current_scene:
		current_scene.queue_free()
	await _ticks(10)
	quit(1 if _bad > 0 else 0)


func _settings(st: StageTheme) -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	var own: String = OWNER.get(st.hero_hint, "yi_sun_sin")
	var all: Array = OWNER.values()
	GameSettings.hero_id = StringName(all[(all.find(own) + 1) % all.size()] if _away else own)
	GameSettings.stage_id = st.id
	GameSettings.stage_picked = true
	GameSettings.difficulty_id = StringName(_mode)
	DifficultyList.get_default().all_open = true
	GameSettings.want_stage_list = false
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.lesson_heroes = PackedStringArray()
	HitRecordLog.force = true
	BossRush.armed = true
	RushPath.ask = false
	GameSettings.save_settings()


func _stage(id: String) -> void:
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	_settings(st)
	change_scene_to_file(MAIN)
	await _ticks(20)
	var only := OS.get_environment("HH_SWEEP_CASES").split(".", false)
	for c: String in (only if not only.is_empty() else PackedStringArray(CASES)):
		await _case(id, c)
		var m := current_scene
		if m == null or m.state == null or m.state.is_playing():
			_say(false, "%s %s: 결과 화면에 못 감 → 장면을 새로" % [id, c])
			paused = false
			change_scene_to_file(MAIN)
			await _ticks(20)
			continue
		RunEnd.press(m, &"replay")  # 게임의 '다시 하기'
		await _ticks(20)


## 판이 서고 대장이 나올 때까지.
func _boss_of(m: Node) -> Enemy:
	for i in 60 * 20:
		if m == null or not is_instance_valid(m) or m != current_scene:
			return null
		for n in get_nodes_in_group(Enemy.BOSS_GROUP):
			if n is Enemy and (n as Enemy).data and (n as Enemy).data.is_boss and not (n as Enemy).health.is_dead():
				return n
		await physics_frame
	return null


func _case(id: String, what: String) -> void:
	for i in 600:  # 첫 장면은 읽느라 늦게 선다
		var c := current_scene
		if c and "state" in c and c.state != null and not c.waiting_pick and c.spawner != null:
			break
		await physics_frame
	var m := current_scene
	var tag := "%s/%s %s" % [id, _mode, what]
	if m == null or not ("spawner" in m) or not m.state.is_playing():
		_say(false, tag + ": 판이 안 섬")
		return
	_statics(tag)
	_say(not paused and is_equal_approx(GameTime.base, 1.0), tag + ": 새 판이 멈춤 없이 섬")
	GameTime.set_base(K)
	var p: Player = m.player
	p.health.max = BIG_HP
	p.health.current = BIG_HP
	var b: Enemy = await _boss_of(m)
	if b == null:
		_say(false, tag + ": 대장이 안 나옴")
		return
	if what == "walk":
		_check_place(m, b, tag)
		await _walk(m, b, tag)
		if not is_instance_valid(b) or b.health.is_dead():
			await _to_end(m)
			_say(m.state.result == GameState.Result.VICTORY, tag + ": 싸우다 쓰러뜨림 → 승리로 끝남")
			return
	await _to_frenzy(m, b)
	var ok := await _until(m, b, what)
	if what == "hero":
		GameTime.set_base(1.0)
		p.health.damage(BIG_HP * 10)
		await _ticks(60 * K * 3)
		_say(m.state.result == GameState.Result.DEFEAT and paused, tag + ": 쓰러지고 결과 화면 (때 %s)" % ok)
		return
	await _kill(m, b, tag + " (때 %s)" % ok)


## 대장이 나온 자리: 걸을 곳 안 · 장애물 밖 · 영웅에게서 화면 하나 안.
func _check_place(m: Node, b: Enemy, tag: String) -> void:
	var sp: EnemySpawner = m.spawner
	var at := b.global_position
	var bad := ""
	if not WalkArea.contains(sp.walk_area, at):
		bad += " 걸을 곳 밖"
	if sp.blocked_check.is_valid() and bool(sp.blocked_check.call(at, 0.0)):
		bad += " 장애물 속"
	_say(bad == "", "%s: 나온 자리 %s 영웅까지 %.0f%s" % [tag, at.round(), at.distance_to(m.player.global_position), bad])


## 영웅 움직임: 대장 둘레를 돌다 가끔 내닫는다. 체력은 늘 가득.
func _move(m: Node, b: Enemy, t: int) -> void:
	var p: Player = m.player
	if p.is_dead():
		return
	p.health.current = p.health.max
	var to := b.global_position - p.global_position if is_instance_valid(b) else Vector2.DOWN
	var want := to.normalized() if to.length() > 230.0 else to.normalized().rotated(1.7)
	p.set_move_input(want)
	if t % 95 == 0:
		p.request_dash(want.rotated(0.6 if t % 190 == 0 else -0.6))
	if t % 20 == 0 and not paused:
		(p.get_node("SkillCaster") as SkillCaster).combo_tap()
	if m.is_choosing():
		m.seal_choice.pick(0)


func _calls(m: Node) -> String:
	var out := PackedStringArray()
	for n in m.hud.get_children():
		if n is AllyCallButton:
			(n as AllyCallButton).rules.fill_s = 9999.0
			out.append("아군 %s" % (n as AllyCallButton).call_ally())
	var s: HomeSummonButton = m.hud.summon_button
	if s and s.rules.active():
		out.append("함께 %s" % s.summon())
	return " ".join(out)


## 100초 동안 싸우며 체력을 조금씩 내린다. 멈춰 선 가장 긴 틈 (기절·외침·답 창은 뺌).
func _walk(m: Node, b: Enemy, tag: String) -> void:
	var gap := 0.0
	var worst := 0.0
	var why := ""
	var shut := {}
	var out := 0.0
	var serial := -1
	for t in 60 * 100:
		if not is_instance_valid(b) or b.health.is_dead() or not m.state.is_playing():
			break
		_move(m, b, t)
		if t == 300 and _away:
			print("[sweep] %s: 부르기 겹침 → %s" % [tag, _calls(m)])
		if t % 600 == 599:  # 10초마다 8%씩 (문턱들을 차례로 넘게)
			b.health.damage(maxi(int(b.health.max * 0.08 / maxf(b.damage_mult(), 0.05)), 1))
		await physics_frame
		if not is_instance_valid(b) or b.health.is_dead():
			break
		var a := b.attack
		var busy := b.is_stunned() or BossFrenzyRoar.roaring(b) or BossBreak.broken(b) or BossPilsalAnswer.answering(b) or BossBreakCheck.checking(b) or b.phase_invuln > 0.0 or paused
		if a.windup_serial != serial or a.is_busy() or busy:
			serial = a.windup_serial
			gap = 0.0
			shut.clear()
		else:
			gap += 1.0 / 60.0
			var g := _gate(b)
			shut[g] = int(shut.get(g, 0)) + 1
			if gap > worst:
				worst = gap
				why = "%s | 닫힌 문(틱) %s, %.0f초째" % [_why(b), str(shut), t / 60.0]
		var sp: EnemySpawner = m.spawner
		out = maxf(out, WalkArea.clamp_point(sp.walk_area, b.global_position).distance_to(b.global_position))
	_say(worst < 9.0, "%s: 공격 없는 가장 긴 틈 %.1f초 [%s]" % [tag, worst, why])
	_say(out < 60.0, "%s: 걸을 곳 밖으로 나간 거리 %.0f" % [tag, out])


## 지금 공격 시작을 막는 첫 문.
func _gate(b: Enemy) -> String:
	var a := b.attack
	var p := MetaRef.valid(b.target) as Player
	if b.is_frozen():
		return "멈춤"
	if a.hold_left > 0.0:
		return "붙잡힘"
	if a._cooldown > 0.0:
		return "쉼"
	if p == null or not (a._chained or b.global_position.distance_to(p.global_position) <= a.data.trigger_range + a._walkup()):
		return "거리"
	if a.start_check.is_valid() and not bool(a.start_check.call(b.global_position)):
		return "화면밖·내닫기"
	if TellUnderUi.banner_holding():
		return "글 띠"
	if SetPieceHush.holding():
		return "아군 고요"
	if not EnemyLeap.can_start(a.data):
		return "뛰기 상한"
	if BossBigBeat.active(b):
		return "필살 %d" % BossBigBeat.of(b).state
	if a.big_defer.is_valid() and bool(a.big_defer.call()):
		return "미루기"
	if not a.data.bypass_cap and EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
		return "동시 상한"
	return "없음"


func _why(b: Enemy) -> String:
	var a := b.attack
	var p := MetaRef.valid(b.target) as Player
	var bb := BossBigBeat.of(b)
	return "%s st%d cd%.1f hold%.1f chain%s start%s hush%s defer%s dist%.0f/%.0f beat%s frenzy%s gate%s" % [
		a.data.resource_name if a.data else "-", a.state, a._cooldown, a.hold_left, a.is_chaining(),
		not a.start_check.is_valid() or bool(a.start_check.call(b.global_position)),
		a.hush_hold.is_valid() and bool(a.hush_hold.call()), a.big_defer.is_valid(),
		b.global_position.distance_to(p.global_position) if p else -1.0, a.data.trigger_range if a.data else 0.0,
		bb.state if bb else -1, BossFrenzy.on(b), SetPieceHush.holding() or TellUnderUi.banner_holding()]


## 광폭까지 (그 뒤에야 쓰러뜨릴 수 있다).
func _to_frenzy(m: Node, b: Enemy) -> void:
	for t in 60 * 60:
		if not is_instance_valid(b) or b.health.is_dead():
			return
		_move(m, b, t)
		if b.health.killable and BossFrenzy.on(b) and not BossFrenzyRoar.roaring(b) and not b.has_meta(BossFrenzy.PENDING):
			return
		if not BossFrenzy.on(b) and t % 60 == 0 and b.phase_invuln <= 0.0:  # 광폭 문턱 바로 위로 내리고 작은 한 방 (게임 길 그대로)
			var line := FrenzyRoll.floor_hp(FrenzyRoll.line(b), b.health.max)
			b.health.current = mini(b.health.current, line + 2)
			b.health.damage(maxi(ceili(5.0 / maxf(b.damage_mult(), 0.05)), 1))
		await physics_frame


## 그 순간까지 (못 만나면 false).
func _until(m: Node, b: Enemy, what: String) -> bool:
	for t in 60 * 45:
		if not is_instance_valid(b) or b.health.is_dead():
			return false
		_move(m, b, t)
		b.health.current = clampi(b.health.current, int(b.health.max * (0.12 if t > 600 else 0.4)), int(b.health.max * (0.14 if t > 600 else 1.0)))  # 10초 뒤 광폭 절정 필살 줄 아래로
		match what:
			"windup", "walk":
				if b.attack.state == EnemyAttack.State.WINDUP:
					return true
			"answer", "hero":
				if BossPilsalAnswer.answering(b) or b.has_meta(BossPilsalAnswer.MUST_HIT):
					return true
			"floor":
				if BossDebuff.busy(b) or not get_nodes_in_group(GroundPatch.GROUP).is_empty():
					return true
			"calls":
				if m.spawner._warnings > 0 or (m.spawner.call_queue and m.spawner.call_queue.pending() > 0):
					return true
		await physics_frame
	return false


func _kill(m: Node, b: Enemy, tag: String) -> void:
	var p: Player = m.player
	var sp: EnemySpawner = m.spawner
	p.health.current = p.health.max
	for i in 60 * 10:  # 무적(단계 넘김)이 끝나면 그 자리에서 쓰러뜨린다
		b.health.current = mini(b.health.current, 1)
		b.health.damage(BIG_HP)
		if b.health.is_dead():
			break
		await physics_frame
	GameTime.set_base(1.0)  # 처치 연출은 실제 시간, 무적은 판 시간이라 배속을 풀고 본다
	if not b.health.is_dead():
		_say(false, tag + ": 대장이 안 쓰러짐")
		return
	await physics_frame
	var hp := p.health.current
	var late := 0
	for t in 60 * 40:
		if not m.state.is_playing():
			break
		late = maxi(late, sp.alive_count())
		p.set_move_input(Vector2.from_angle(t * 0.02))
		await physics_frame
	var left := PackedStringArray()
	if p.health.current < hp:
		left.append("쓰러진 뒤 영웅 피해 %d (%s)" % [hp - p.health.current, str(p.hit_log.get(&"last"))])
	if late > 0:
		left.append("남거나 새로 나온 적 %d" % late)
	if p.has_meta(BossDebuff.HELD):
		left.append("디버프 묶임")
	if p.hinder.locked() or p.hinder.walk_blocked() or p.cc_guard.rooted():
		left.append("영웅 묶임")
	if p.get_meta(FixedGiant.CURRENT, Vector2.ZERO) != Vector2.ZERO:
		left.append("조류")
	if not get_nodes_in_group(BossPilsalAnswer.GROUP).is_empty():
		left.append("답 물체 %d" % get_nodes_in_group(BossPilsalAnswer.GROUP).size())
	if EnemyAttack.active_windups != 0 or EnemyAttack.volley_windups != 0:
		left.append("예고 수 %d/%d" % [EnemyAttack.active_windups, EnemyAttack.volley_windups])
	for n in sp.get_children():
		if (n is SlipField or n is BossMark or n is FuseBlast or n is EnemyArrow) and not n.is_queued_for_deletion():
			left.append(str((n.get_script() as Script).get_global_name()))
	_say(m.state.result == GameState.Result.VICTORY, tag + ": 승리로 끝남")
	_say(left.is_empty(), tag + ": 남은 것 [%s]" % ", ".join(left))
	await _ticks(5)


## 결과가 날 때까지 (연출은 실제 시간).
func _to_end(m: Node) -> void:
	GameTime.set_base(1.0)
	for i in 60 * 40:
		if not m.state.is_playing():
			return
		await physics_frame


# --- static 값 ---

func _find_statics(dir: String) -> void:
	var re := RegEx.create_from_string("(?m)^static var (\\w+)")
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for r in re.search_all(FileAccess.get_file_as_string(dir + "/" + f)): _vars.append([dir + "/" + f, r.get_string(1)])
	for d in DirAccess.get_directories_at(dir): _find_statics(dir + "/" + d)


func _statics(tag: String) -> void:
	for v: Array in _vars:
		var s := load(v[0]) as Script
		var key := "%s:%s" % [String(v[0]).get_file(), v[1]]
		var now := _short(s.get(v[1]))
		if not _base.has(key):
			_base[key] = now
		elif _base[key] != now and _seen.get(key, "") != now:
			_seen[key] = now
			print("[sweep-static] %s: %s 처음 %s → %s" % [tag, key, _base[key], now])


static func _short(v: Variant) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			return "{%d}" % (v as Dictionary).size()
		TYPE_ARRAY:
			return "[%d]" % (v as Array).size()
		TYPE_OBJECT:
			return "obj" if is_instance_valid(v) else "지워진 객체"
		TYPE_CALLABLE:
			return "call" if (v as Callable).is_valid() else "call-"
	var t := str(v)
	return t.substr(0, 60)
