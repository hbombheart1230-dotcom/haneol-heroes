extends SceneTree
## 대장 디버프에 일부러 걸렸을 때의 아픔 (메인 12-24): 난이도 셋 × 손 둘 × 12번. 진짜 main 장면·진짜 난이도 배율.
## 손: stand = 걸리고 가만히 · free = 걸린 뒤 0.4초에 빠져나옴. 졸병은 치운다.
## 잃은 몫 = 디버프 타 + 터짐 + 지옥의 겹치는 수 (own). 바닥이 깔린 동안 대장의 다른 수에 맞은 것은 따로 (other).
## walk = 예고 원 안에서 걸어 다니다 맞음 · walkraw = 무적·버팀을 지우지 않고 그대로 (안 걸린 까닭을 적는다). HH_PAIN_HANDS=walk-walkraw 로 고른다.
## env: HH_PAIN = galohan · oshiwake · soda · galdahap · mukpo · shimazu.  줄: PAIN (판마다), PAINSUM (모음)

const BOSS := {
	"galohan": ["manchuria_395", "gwanggaeto"], "oshiwake": ["silla_relief_400", "gwanggaeto"], "soda": ["tsushima_1419", "sejong"],
	"galdahap": ["gyeongbokgung_1433", "sejong"], "mukpo": ["mukpodo_garden", "shin_saimdang"], "shimazu": ["noryang_1598", "yi_sun_sin"]}
const TRIES := 12
var _list: DifficultyList  # 쥐고 있어야 all_open이 안 풀린다 (놓으면 다음 load가 새로 읽어 어려움·지옥이 닫힘)
const MODES: Array[StringName] = [&"normal", &"hard", &"hell"]


func _initialize() -> void:
	create_timer(2400.0, true, false, true).timeout.connect(quit)
	_run()


func _run() -> void:
	var who := OS.get_environment("HH_PAIN")
	if not BOSS.has(who):
		print("PAIN HH_PAIN 없음: ", who)
		quit(1)
		return
	GameSettings.settings_path = GameSettings.test_path()
	_list = DifficultyList.get_default()
	_list.all_open = true
	for mode in 3:
		GameSettings.difficulty_id = MODES[mode]
		SkillGrowthData.mode = mode
		seed(7)
		ShotStage.skip_menus(StringName(BOSS[who][0]), StringName(BOSS[who][1]))
		var main: Node = load("res://scenes/main.tscn").instantiate()
		var st := load("res://data/stages/%s.tres" % BOSS[who][0]) as StageTheme
		if not main.stages.has(st):  # 장면 목록에 없는 전장은 어려움·지옥이 닫힌다 (game_autopilot과 같은 길)
			main.stages.append(st)
		main.run_config = main.run_config.duplicate()  # 여는 규칙을 안 거치고 이 난이도로 (오시와케·시마즈 전장은 순서가 뒤라 닫혀 있다)
		main.run_config.difficulty_level = mode
		main._difficulty_auto = false
		root.add_child(main)
		for i in 10:
			await process_frame
		(main.get_node("EnemySpawner") as EnemySpawner).active = false
		for i in 90:
			await process_frame
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		var p := main.get_node("Player") as Player
		sp.waves.phase = WaveRunner.Phase.BOSS
		sp.active = true
		var e := sp.spawn_boss()
		for i in 300:
			p.health.current = p.health.max
			await process_frame
		if e.difficulty_mode != mode:
			print("PAINSUM %s 난이도가 안 걸림: 고른 %d 대장 %d" % [who, mode, e.difficulty_mode])
			quit(1)
			return
		print("PAIN %s 난이도 %d (대장 %d) 영웅 체력 %d" % [who, mode, e.difficulty_mode, p.health.max])
		var hit := _attack(e)
		var hands := OS.get_environment("HH_PAIN_HANDS")
		for hand: String in (hands.split("-", false) if hands != "" else PackedStringArray(["stand", "free"])):
			var own: Array[float] = []
			var other: Array[float] = []
			var held: Array[float] = []
			for i in TRIES:
				var r := await _try(main, e, p, hit, hand, i)
				if r.is_empty():
					continue
				own.append(r[0])
				other.append(r[1])
				held.append(r[2])
			print("PAINSUM %s %d %s 걸린 %d/%d | own 평균 %.1f%% 최대 %.1f%% | other 평균 %.1f%% 최대 %.1f%% | 붙들림 평균 %.2f초 최대 %.2f초" % [
				who, mode, hand, own.size(), TRIES, _mean(own) * 100.0, _top(own) * 100.0, _mean(other) * 100.0, _top(other) * 100.0, _mean(held), _top(held)])
		main.queue_free()
		for i in 20:
			await process_frame
	quit()


func _mean(a: Array[float]) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s / maxi(a.size(), 1)


func _top(a: Array[float]) -> float:
	return a.max() if a.size() > 0 else 0.0


func _attack(e: Enemy) -> EnemyAttackData:
	var s := BossFrenzySkill.data_of(e)
	if s.trade_in == null:
		return BossFrenzySkill.built(s, e)
	for x: EnemyAttackData in BossFrenzySkill.swapped(e.attack.patterns, e.data, e.difficulty_mode):
		if x.has_meta(BossFrenzySkill.TRADE):
			return x
	return null


func _clean(main: Node, e: Enemy) -> void:
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	for x in e.get_parent().get_children():
		if x is Enemy and x != e:
			x.queue_free()
	e.health.current = e.health.max


## 한 번. [own, other, 붙들린 초] (안 걸렸으면 빈 것).
func _try(main: Node, e: Enemy, p: Player, d: EnemyAttackData, hand: String, i: int) -> Array:
	var a := e.attack
	BossDebuff.clear(e)
	var old := BossDebuff.floor_of(e)
	if old:
		old.queue_free()
	a.cancel()
	p.halt()
	p.set_move_input(Vector2.ZERO)
	var reach := d.radius * 0.7 if d.kind == EnemyAttackData.Kind.CONE else 300.0 if d.kind == EnemyAttackData.Kind.SLAM else d.length * 0.75
	for f in 40:  # 앞 판의 자취가 가라앉게
		_clean(main, e)
		a.hold(0.2)
		await physics_frame
	p.global_position = WalkArea.clamp_point(p.walk_area, e.global_position + Vector2.from_angle(TAU * i / TRIES) * reach) if p.walk_area.size() >= 3 else e.global_position + Vector2.from_angle(TAU * i / TRIES) * reach
	if hand != "walkraw":
		p.cc_guard = CcGuard.new()
	p.dash.charges = p.dash.max_charges
	p.health.current = p.health.max
	a.last_kind = -1
	var began := false
	for f in 240:
		_clean(main, e)
		if hand != "walkraw":
			p._hurt_cd = 0.0
			p._skill_invuln = 0.0
		p.health.current = p.health.max
		if a.state == EnemyAttack.State.WINDUP and a.data == d:
			began = true
			break
		if a.state != EnemyAttack.State.READY:
			a.cancel()
		if AttackSwap.to(a, d):
			a.hold_left = 0.0
			a._cooldown = 0.0
		await physics_frame
	if not began:
		print("PAIN 못 시작 %s %d" % [hand, i])
		return []
	var hp := p.health.current
	var own := 0.0
	var other := 0.0
	var held := 0.0
	var caught := false
	var struck := false
	var tail := 0
	var clock := EnemyAttack.now_sec()
	var strikes := a.strikes
	var near := 0  # 대장이 친 뒤 몇 틀 안인가
	var was_on := false
	var log := PackedStringArray()
	var why := ""
	for f in 720:
		_clean(main, e)
		if hand.begins_with("walk") and not struck:  # 과녁 둘레 40px 안을 오간다
			var aim := a.target_point if d.kind == EnemyAttackData.Kind.SLAM else p.global_position
			var off := p.global_position - aim
			p.set_move_input(-off.normalized() if off.length() > 40.0 else Vector2.from_angle(f / 9.0))
			why = "맞음직전: 안 %s 과녁까지 %.0f 빠르기 %.0f 버팀 %.2f 맞은뒤무적 %.2f 기술무적 %.2f 내닫는중 %s 날아감 %s 피함 %s" % [a.contains(p.global_position), off.length(), p.velocity.length(),
				p.cc_guard._left, p._hurt_cd, p.skill_invuln_left(), p.is_dashing(), p.knock.active(), a._evaded]
		await physics_frame
		var run := BossDebuff.of(e)
		var fl := BossDebuff.floor_of(e)
		var on := run != null or (fl != null and (fl.covers(p.global_position) or fl is Whiteout))
		struck = struck or a.last_struck == d and a.state != EnemyAttack.State.WINDUP
		var now := EnemyAttack.now_sec()  # 싸움 시계: 맞는 순간의 멈춤은 안 센다
		near = 3 if a.strikes != strikes or (was_on and run == null) else near - 1
		strikes = a.strikes
		was_on = run != null
		if on:
			caught = true
			held += now - clock
			if hand == "free" and held > 0.4:
				_escape(e, p, run, fl)
		else:
			p.set_move_input(Vector2.ZERO)
		clock = now
		var lost := hp - p.health.current
		hp = p.health.current
		if lost > 0:
			var by := a.last_struck
			var mine := near > 0 and (by == d or by == d.follow_up)  # 전장의 불바닥 등은 빼고
			own += float(lost) / p.health.max if mine else 0.0
			other += 0.0 if mine else float(lost) / p.health.max
			log.append("%.2f초 -%d %s" % [f / 60.0, lost, "own" if mine else ("바닥" if near <= 0 else by.move_name)])
		var chain := a.is_chaining() or (a.is_chain_hit() and a.state == EnemyAttack.State.WINDUP)
		tail = tail + 1 if struck and not on and not chain else 0
		if tail > 20:
			break
	print("PAIN %s %d 걸림 %s 붙들림 %.2f own %.1f%% other %.1f%% %s" % [hand, i, caught, held, own * 100.0, other * 100.0, ", ".join(log)])
	if hand.begins_with("walk"):
		print("PAIN 까닭 %s %d 걸림 %s 맞음 %s | %s" % [hand, i, caught, a.last_hit, why])
	return [own, other, held] if caught else []


func _escape(e: Enemy, p: Player, run: RefCounted, fl: SlipField) -> void:
	var away := (p.global_position - e.global_position).normalized()
	if run is BossCage:
		var c := run as BossCage
		p.set_move_input((c.center + c.way_out() * (c.d.cage_px + 60.0) - p.global_position).normalized())
		return
	if fl != null and run == null and not (fl is Whiteout):
		var out := p.global_position - fl.global_position
		away = out.normalized() if out.length() > 1.0 else away
		p.set_move_input(away)
	if not p.is_dashing():
		p.request_dash(away)
