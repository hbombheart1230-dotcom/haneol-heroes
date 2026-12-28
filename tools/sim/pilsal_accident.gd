extends SceneTree
## 필살 답이 '얻어걸리는' 비율 (메인 12-22, 사용자 "그냥 뚜까패다보면 얻어걸림"): 답을 전혀 노리지 않는 손이 큰 필살을 몇 %나 푸는가. 목표 5% 아래.
## 진짜 main 장면에서 그 전장 우두머리(설정·틀 그대로)와 싸우게 두고, 큰 필살을 게임 길 그대로 거듭 걸어 답이 풀렸는지 센다.
## 손은 답 물체·탄·창을 보지 않는다 (겨눔은 게임 자동 겨눔 그대로):
##   mash  = 우두머리에 붙어 탭 연타 + 기술 쏟기 + 우두머리 쪽으로 자주 내닫기
##   dodge = 같은 공격, 대신 둘레를 돌며 아무 쪽으로나 자주 내닫기 (피하려는 내닫기에 저절로 되받아지는지)
##   near  = 답을 모른 채 덫 둘레(이만주)를 돌아다니며 졸병과 싸우고, 붉은 원이 뜨면 0.3초 뒤 아무 쪽으로나 내닫는 손 (12-23 메인 걱정거리)
##   know  = 답을 아는 손 (HH_ACC_HAND=know): 답 물체가 서고 0.45초 뒤 가장 가까운 것 곁으로 가 (멀면 내닫기 한 번) 친다. 물체가 없으면 mash처럼. 90% 위가 목표.
## 성공 = 큰 필살 하나가 끝나기 전에 BossPilsalAnswer.OK 또는 BossBreakCheck.OK가 는 것 (작은 필살은 걸지 않음: COUNT를 0으로 두고 건다).
## 영웅은 무적이 아니라 매 프레임 체력을 채운다 (무적을 길게 주면 대장이 무적 끝까지 예고를 늘려 얼어붙음, BossFrameRead.land_windup — 12-22 첫 표를 버린 까닭).
## 우두머리 체력은 늘 가득 (단계·광폭 없이 첫 큰 필살만 거듭).
##
## godot --headless --path . --fixed-fps 60 -s res://tools/sim/pilsal_accident.gd
## env: HH_ACC_STAGE (전장 id, 여럿이면 - 로, 필수) · HH_ACC_HERO (id, 여럿이면 -, 빈 칸 = 넷) · HH_ACC_HAND (mash·dodge, 빈 칸 = 둘)
##      HH_ACC_SCENES (장면 수, 기본 3) · HH_ACC_TRIES (장면마다 필살 수, 기본 6) · HH_ACC_GROW (기술 모습 단계 더하기, 기본 2) · HH_ACC_MODE (0·1·2)
##   out  = 답이 없는 작은 필살을 걸고, 패다가 마지막 타의 범위가 굳은 뒤 0.25초에 살 곳으로 내닫기 한 번 + 걷기 ([acc-range] = 피한 수, 12-23)
##   slip = 답은 모르고 범위만 피하는 손: 굳은 뒤 0.35초에 옆으로 내닫기 한 번, 그 뒤 걷지 않는다 (큰 필살)
## 줄: [acc] 하나씩 · [acc-sum] stage boss hero hand mode ok n pct  (표: tools/sim/pilsal_accident_table.py)

const HEROES := "yi_sun_sin-gwanggaeto-shin_saimdang-sejong"
const LIMIT := 60 * 120  # 필살 하나를 기다리는 가장 긴 프레임 (와키: 군기 꽂기 + 답 창 20초)
const KnowHands := preload("res://tools/sim/pilsal_know_hands.gd")
const OutHand := preload("res://tools/sim/pilsal_out_hand.gd")
const RESULTS: Array[StringName] = [&"pilsal_answer_ok", &"boss_check_ok"]

var _rng := RandomNumberGenerator.new()
var _out_hand := OutHand.new()  # out 손
var _dash_in := 0.0
var _side := 1.0
var _lock_f := 0  # out 손: 굳기 전 마지막 프레임
var _refl := 0  # 이번 필살에 되받아 맞힌 가장 많은 수
var _still_hurt := 0  # 숨죽이기 창 안에서 영웅이 맞은 수 (갈다합, 0이어야 함)
var _seen := {}  # 답 물체 id → 처음 본 프레임
var _spot := ""  # know: 마지막 답 물체 자리 · 남은 정도
var _left := ""
var _nth := 0  # 거는 필살 앞에 센 수 (0 = 첫 필살 = 큰 것 · 1 = 작은 필살)
var _roam_to := Vector2.INF
var _leap_f := 0
var _went := 0  # know: 마지막으로 내달은 답 물체 id


func _env(name: String, fallback: String) -> String:
	var v := OS.get_environment(name)
	return v if v != "" else fallback


func _initialize() -> void:
	AimKeepData.get_default().on = OS.get_environment("HH_AIM_KEEP_OFF") != "1"  # 짝 측정 '전'
	_run()


func _run() -> void:
	var stages := _env("HH_ACC_STAGE", "hansan_1592").split("-", false)
	var heroes := _env("HH_ACC_HERO", HEROES).split("-", false)
	var hands := _env("HH_ACC_HAND", "mash-dodge").split("-", false)
	var scenes := int(_env("HH_ACC_SCENES", "3"))
	var tries := int(_env("HH_ACC_TRIES", "6"))
	var mode := int(_env("HH_ACC_MODE", "0"))
	root.size = Vector2i(720, 1280)
	for stage in stages:
		for hero in heroes:
			for hand in hands:
				var ok := 0
				var n := 0
				var boss := "?"
				for s in scenes:
					var got: Dictionary = await _scene(StringName(stage), StringName(hero), hand, tries, mode, 1000 + s * 17)
					ok += int(got["ok"])
					n += int(got["n"])
					boss = str(got["boss"])
				print("[acc-sum] stage %s boss %s hero %s hand %s mode %d ok %d n %d pct %.0f" % [stage, boss, hero, hand, mode, ok, n, 100.0 * ok / maxi(n, 1)])
	print("[acc] done")
	quit()


## 장면 하나: 우두머리를 세우고 큰 필살을 tries번.
func _scene(stage: StringName, hero: StringName, hand: String, tries: int, mode: int, seed_value: int) -> Dictionary:
	var out := {"ok": 0, "n": 0, "boss": "?"}
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(seed_value)
	_rng.seed = seed_value
	var main: Node = await ShotStage.open(self, stage, hero, seed_value)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	var c := p.get_node("SkillCaster") as SkillCaster
	(main.get("build") as RunBuild).set_level_vfx(int(_env("HH_ACC_GROW", "2")))
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	if e == null:
		print("[acc] 우두머리 없음 %s" % stage)
		await _close(main)
		return out
	out["boss"] = String(e.data.id)
	_nth = BossPilsalAnswer.data_of(e).big_count if hand == "out" else 0  # 큰 것을 다 쓴 뒤 = 작은 필살
	e.difficulty_mode = mode
	_still_hurt = 0
	p.health.damaged.connect(func(_n: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void:
		if is_instance_valid(e) and e.has_meta(&"pilsal_still") and applied > 0:
			_still_hurt += 1
			print("[acc-hurt] 숨죽이기 창 안에서 맞음 %d hero %s hand %s" % [applied, hero, hand]))
	for i in 240:  # 등장 연출
		await process_frame
	if not BossPilsalAnswer.data_of(e).big_first:  # 광폭의 절정에만 답이 있는 대장 (소다 12-23): 광폭까지 보낸 뒤 절정을 거듭
		await _into_frenzy(main, e, p)
	for k in tries:
		var r: Dictionary = await _one(main, e, p, c, hand)
		if r.is_empty():
			break
		out["n"] += 1
		out["ok"] += 1 if r["ok"] else 0
		print("[acc-range] stage %s hero %s hand %s 굳은 범위 밖으로 피함 %d / %d 반격 서두름 %d 창밖 %d 받아침 %d" % [stage, hero, hand, int(e.get_meta(&"pilsal_range_dodged", 0)), out["n"], int(e.get_meta(PilsalCounterAnswer.RUSHES, 0)), int(e.get_meta(PilsalCounterAnswer.MISSES, 0)), int(e.get_meta(PilsalCounterAnswer.OKS, 0))])
		print("[acc] stage %s hero %s hand %s seed %d try %d ok %s at %.2f" % [stage, hero, hand, seed_value, k, r["ok"], r["at"]])
	if _still_hurt > 0:
		print("[acc-hurt-sum] hero %s hand %s hits %d" % [hero, hand, _still_hurt])
	await _close(main)
	return out


## 게임 길로 광폭까지 (문턱 아래로 깎고 외침이 끝나길 기다림).
func _into_frenzy(main: Node, e: Enemy, p: Player) -> void:
	for i in 1800:
		p.health.current = p.health.max
		if main.call("is_choosing"):  # 고르는 판이 뜨면 싸움이 멈춘다
			(main.get("seal_choice") as SealChoice).pick(0)
		if not BossFrenzy.on(e):
			e.health.current = maxi(roundi(e.health.max * 0.08), 1)
			BossPhases.on_damaged(e)
		elif not e.has_meta(BossFrenzy.PENDING) and not BossFrenzyRoar.roaring(e) and e.phase_invuln <= 0.0:
			print("[acc-frenzy] %d틀 뒤 광폭" % i)
			return
		await process_frame
	print("[acc-frenzy] 광폭이 안 켜짐: 켜짐 %s 미룸 %s 외침 %s 무적 %.1f 공격 %d 이어치기 %s 쉼 %.1f 멈춤 %s" % [BossFrenzy.on(e), e.has_meta(BossFrenzy.PENDING), BossFrenzyRoar.roaring(e), e.phase_invuln,
		e.attack.state, e.attack.is_chaining(), e.attack.hold_left, paused])


func _close(main: Node) -> void:
	main.queue_free()
	for i in 5:
		await process_frame


func _oks(e: Enemy) -> int:
	var n := 0
	for m in RESULTS:
		n += int(e.get_meta(m, 0))
	return n


## 큰 필살 하나. {ok, at} — at = 걸린 뒤 풀린 초 (안 풀렸으면 끝난 초). 못 걸면 빈 표.
func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	var bb := BossBigBeat.of(e)
	if bb == null or bb.clock == null:
		return {}
	var armed := false
	var before := _oks(e)
	var downs := int(e.get_meta(BossBigBeat.DOWNS, 0))
	var breaks := 0  # 걸릴 때의 무력화 수 (막대가 다 차 접힌 필살을 가림)
	var t0 := 0.0
	for f in LIMIT:
		if not is_instance_valid(e) or not is_instance_valid(p) or p.is_dead():
			print("[acc] 못 검: 대장·영웅이 없음 (쓰러짐 %s)" % (is_instance_valid(p) and p.is_dead()))
			return {}
		if main.call("is_choosing"):
			(main.get("seal_choice") as SealChoice).pick(0)
		e.health.current = e.health.max
		p.health.current = p.health.max
		var busy := bb.state == BossBigBeat.State.RUN or bb.state == BossBigBeat.State.FIGHT
		if not armed:
			if busy:
				armed = true
				_refl = 0
				before = _oks(e)
				downs = int(e.get_meta(BossBigBeat.DOWNS, 0))
				breaks = int(e.get_meta(BossBreak.COUNT, 0))
				t0 = EnemyAttack.now_sec()
			elif bb.state == BossBigBeat.State.WAIT:
				e.set_meta(BossBigBeat.COUNT, _nth)  # 늘 첫 필살 = 큰 것 (out 손은 작은 것)
				e.remove_meta(BossPilsalAnswer.BIG_FRENZY)  # 광폭의 절정에만 답이 있는 대장도 늘 큰 것
				bb.clock.pending = true
				bb.left = 0.0
				if f % 300 == 299 and OS.get_environment("HH_ACC_DEBUG") == "1":
					print("[acc-dbg] f %d now %.2f state %d timer %.2f move %s dist %.0f planted %d broken %d live %d paused %s hold %.2f" % [f, EnemyAttack.now_sec(), e.attack.state, e.attack._timer, e.attack.data.move_name,
						p.global_position.distance_to(e.global_position), int(e.get_meta(BossFlag.PLANTED, 0)), int(e.get_meta(BossFlag.BROKEN, 0)), BossFlag.live(e).size(), paused, e.attack.hold_left])
				if f > 180 and BossFlag.pilsal_blocked(e):
					_plant(e)
		else:
			var at := EnemyAttack.now_sec() - t0
			_refl = maxi(_refl, int(e.get_meta(&"pilsal_reflect_hits", 0)))
			if _oks(e) > before:
				return {"ok": true, "at": at}
			if at < 1.5 and _oks(e) == before and (int(e.get_meta(BossBigBeat.DOWNS, 0)) > downs or bb.state == BossBigBeat.State.WAIT):
				print("[acc] 접힘 at %.2f (시작하자마자 끊긴 필살: 안 셈, 다시 건다)" % at)
				armed = false
				continue
			if int(e.get_meta(BossBigBeat.DOWNS, 0)) > downs or bb.state == BossBigBeat.State.WAIT:
				print("[acc-end] 되받음 %d 피함 %d " % [_refl, int(e.get_meta(PilsalRange.DODGED, 0))] + "hero %s hand %s at %.2f 무력화 %d (+%d) 지금휘청 %s 묶임 %.2f 마지막칼 %s 다리 %s" % [p.hero.id, hand, at, int(e.get_meta(BossBreak.COUNT, 0)), int(e.get_meta(BossBreak.COUNT, 0)) - breaks,
					BossBreak.broken(e), e._stun_left, e.has_meta(PilsalCounterAnswer.SERIAL), e.attack.data.move_name])
				if hand == "out":
					print("[acc-trace]%s" % _out_hand.trace)
					print("[acc-out] %s hero %s boss %s" % [_out_hand.said, Vector2i(p.global_position), Vector2i(e.global_position)])
				if hand == "know":
					print("[acc-miss] hero %s boss %s spot %s last_left %s knock %d" % [Vector2i(p.global_position), Vector2i(e.global_position), _spot, _left, p.knock.starts])
				return {"ok": false, "at": at}
		_play(e, p, c, hand, f)
		await _frame(armed)
	print("[acc] 못 검: state %d pending %s blocked %s attack %d stunned %s" % [bb.state, bb.clock.pending, BossFlag.pilsal_blocked(e), e.attack.state, e.is_stunned()])
	return {}


## 군기가 필살의 힘인 우두머리 (와키): 3초 넘게 꽂힌 군기가 없으면 군기 꽂기를 다음 공격으로 (평소 고르기 운을 기다리지 않게).
func _plant(e: Enemy) -> void:
	var a := e.attack
	if a.state != EnemyAttack.State.READY or a.is_chaining() or e.is_stunned():
		return
	for d in a.patterns:
		if d.spawn_on_strike and a.data != d:
			AttackSwap.to(a, d)
			return


## 프레임 하나 기다림 (영상 도구가 덮어 찍는다).
func _frame(_armed: bool) -> void:
	await process_frame


## 답을 모르는 손 한 프레임.
func _play(e: Enemy, p: Player, c: SkillCaster, hand: String, f: int) -> void:
	var off := e.global_position - p.global_position
	var to := off.normalized() if off.length() > 1.0 else Vector2.DOWN
	var aa := c.auto_attack()
	var melee := aa != null and aa.stats().use_melee
	var body := e.body_radius * e.size_mult
	var stand := body + (aa.stats().melee_range * 0.5 if melee else 160.0)
	if hand == "dodge":
		if f % 90 == 0:
			_side = 1.0 if _rng.randf() < 0.5 else -1.0
		p.set_move_input((to.orthogonal() * _side + to * clampf((off.length() - stand) / 80.0, -1.0, 1.0)).normalized())
	else:
		p.set_move_input(to if off.length() > stand else Vector2.ZERO)
	if hand == "know" and _go(e, p, c, f):
		return
	if hand == "near" and _roam(e, p, c, f):
		return
	if hand == "out" and _out_hand.go(e, p):
		return
	if hand == "slip" and _slip(e, p, f):
		return
	_dash_in -= 1.0 / 60.0
	if _dash_in <= 0.0 and not p.is_dashing():
		p.request_dash(to if hand != "dodge" else Vector2.from_angle(_rng.randf() * TAU))
		_dash_in = _rng.randf_range(1.0, 2.2)
	if off.length() > stand + 140.0 and melee:
		return  # 멀면 걸어가기만
	if c.is_ready(SkillCaster.Slot.CHARGE) and not p.is_dashing() and _rng.randf() < 0.05:
		p.facing = to
		c.set(&"hand_at", EnemyAttack.now_sec())
		c.cast(SkillCaster.Slot.CHARGE, _rng.randf_range(0.35, 1.0))
	elif f % int(_env("HH_ACC_TAP", "4")) == 0:  # 탭 (손으로 친 때도 남긴다, HH_ACC_TAP = 몇 틀마다): 반격·내닫기 연계가 열려 있으면 그쪽이 나간다 (실제 손과 같은 길, SkillCaster.preview_slot)
		c.set(&"hand_at", EnemyAttack.now_sec())
		var slot := c.preview_slot()
		if slot == SkillCaster.Slot.COUNTER or slot == SkillCaster.Slot.DASH:
			c.cast(slot)
		else:
			c.combo_tap()


## 덫 둘레를 떠도는 손: 1.2초마다 덫 하나의 160px 안 아무 데로 걷고, 닿는 졸병을 친다. 뛰어들면 0.3초 뒤 아무 쪽으로 내닫는다.
func _roam(e: Enemy, p: Player, c: SkillCaster, f: int) -> bool:
	var a := PilsalTrapAnswer.of(e)
	if a == null or a.live().is_empty():
		return false
	if f % 72 == 0 or _roam_to == Vector2.INF:
		var all := a.live()
		_roam_to = all[_rng.randi() % all.size()] + Vector2.from_angle(_rng.randf() * TAU) * 160.0 * sqrt(_rng.randf())
	var off := _roam_to - p.global_position
	p.set_move_input(off.normalized() if off.length() > 20.0 else Vector2.ZERO)
	_leap_f = _leap_f + 1 if a.leaping() else 0
	if _leap_f == 18:
		p.request_dash(Vector2.from_angle(_rng.randf() * TAU))
	if f % 4 == 0:
		c.set(&"hand_at", EnemyAttack.now_sec())
		c.combo_tap()
	return true


## 답은 모르고 범위만 피하는 손: 굳은 뒤 0.35초에 옆으로 내닫기 한 번, 그 뒤 걷지 않는다 (12-23 시마즈 '피하기가 안 먹힘').
func _slip(e: Enemy, p: Player, f: int) -> bool:
	if not PilsalRange.active(e):
		return false
	p.set_move_input(Vector2.ZERO)
	if not e.has_meta(PilsalRange.LOCKED):
		_lock_f = f
	elif f - _lock_f == 21:
		p.request_dash((e.get_meta(PilsalRange.DIR) as Vector2).orthogonal().rotated(_rng.randf_range(-0.5, 0.5)) * (1.0 if _rng.randf() < 0.5 else -1.0))
	return true


## 답을 아는 손: 갈 답 물체가 있으면 true.
func _go(e: Enemy, p: Player, c: SkillCaster, f: int) -> bool:
	if KnowHands.go(e, p, f, _seen):  # 오이당 · 묵포공 · 죽림공 (12-23)
		return true
	if e.has_meta(&"pilsal_lasso"):
		return _circle(e, p, f)
	if PilsalCounterAnswer.on(e):  # 돌진 반격을 아는 손: 마지막 칼 예고가 뜨면 손을 떼고, 창이 열리고 0.2초 뒤 반격 한 번
		if not PilsalCounterAnswer._final(e):
			return false
		p.set_move_input(Vector2.ZERO)
		_spot = "rush %d" % int(e.get_meta(&"pilsal_counter_rushes", 0))
		var c0 := EnemyAttack.now_sec() - float(e.get_meta(PilsalCounterAnswer.WIN_FROM, INF))
		if c0 >= 0.2 and c0 < 0.5 and c.preview_slot() == SkillCaster.Slot.COUNTER:
			c.cast(SkillCaster.Slot.COUNTER)
		return true
	if e.has_meta(&"pilsal_reflect_hits"):  # 되받기를 아는 손 (글대로, 12-24): 바닥 금빛 자리 + 30px까지 물러나 서 있다가, 불화살이 내닫기 거리 안에 오면 그쪽으로 내닫는다
		var away := p.global_position - e.global_position
		p.set_move_input(away.normalized() if away.length() < BossPilsalAnswer.data_of(e).reflect_min_px + 30.0 else Vector2.ZERO)
		_spot = "reflect %d" % int(e.get_meta(&"pilsal_reflect_hits", 0))
		for n in e.get_parent().get_children():
			if n is EnemyArrow and n.has_meta(BossPilsalAnswer.SHOT) and away.length() >= BossPilsalAnswer.data_of(e).reflect_min_px and (n as Node2D).global_position.distance_to(p.global_position) < p.dash_distance and not p.is_dashing():
				p.request_dash(((n as Node2D).global_position - p.global_position).normalized())
				break
		return true
	if e.has_meta(&"pilsal_still"):  # 숨죽이기를 아는 손: 0.6초 뒤 손을 뗀다
		var sid := (e.get_meta(&"pilsal_still") as Object).get_instance_id()
		if not _seen.has(sid):
			_seen[sid] = f
			var crowd := 0
			var busy := 0
			for n in e.get_parent().get_children():
				if n is Enemy and n != e and not (n as Enemy).health.is_dead():
					crowd += 1
					busy += int((n as Enemy).attack != null and (n as Enemy).attack.state == EnemyAttack.State.WINDUP)
			var warns := 0
			for h in get_nodes_in_group(StageHazards.GROUP):
				for k in h.get_children():
					var clock: Variant = k.get(&"clock")
					warns += int(clock is HazardClock and (clock as HazardClock).warning())
			print("[acc-crowd] 창 열림: 졸병 %d 예고중 %d 사건예고 %d" % [crowd, busy, warns])
		if f - int(_seen[sid]) < 36:
			return false
		_spot = "calm %.2f" % float((e.get_meta(&"pilsal_still") as Object).get("calm"))
		p.set_move_input(Vector2.ZERO)
		return true
	var best: Enemy = null
	for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			if best == null or p.global_position.distance_to((w as Enemy).global_position) < p.global_position.distance_to(best.global_position):
				best = w
	if best == null:
		return false
	var id := best.get_instance_id()
	if not _seen.has(id):
		_seen[id] = f
	if f - int(_seen[id]) < 27:
		return false  # 아직 못 알아챔
	var off := best.global_position - p.global_position
	_spot = "%s dist %d" % [Vector2i(best.global_position), off.length()]
	_left = "%.2f more %s" % [float(best.get_meta(&"pilsal_gauge_left", 1.0)), e.get_meta(&"pilsal_seq_more", 0)]
	p.set_move_input(off.normalized() if off.length() > 80.0 else Vector2.ZERO)
	if off.length() > 330.0 and _went != id and not p.is_dashing() and p.request_dash(off.normalized()):
		_went = id
	if off.length() < 140.0 and f % 4 == 0:
		var slot := c.preview_slot()
		if slot == SkillCaster.Slot.COUNTER or slot == SkillCaster.Slot.DASH:
			c.cast(slot)
		else:
			c.combo_tap()
	return true


## 올가미 감기를 아는 손: 걸리고 0.45초 뒤 감기는 거리 바로 밖을 한쪽으로 돈다 (막히면 반대로), 내닫기 한 번.
func _circle(e: Enemy, p: Player, f: int) -> bool:
	var a: Object = e.get_meta(&"pilsal_lasso")
	var id := a.get_instance_id()
	if not bool(a.get("latched")):
		return false
	if not _seen.has(id):
		_seen[id] = f
		_side = 1.0
	if f - int(_seen[id]) < 27:
		return false
	var off := p.global_position - e.global_position
	_spot = "dist %d turned %.0f" % [off.length(), rad_to_deg(float(a.get("turned")))]
	var out := off.normalized()
	var along := out.orthogonal() * _side
	var ring := BossPilsalAnswer.data_of(e).wrap_min_px + 25.0  # 감기는 거리 바로 밖
	var ahead := e.global_position + out.rotated(-0.5 * _side) * ring
	if not WalkArea.contains(p.walk_area, ahead) and absf(float(a.get("turned"))) < 0.6:
		_side = -_side
		along = -along
	p.set_move_input((along + out * clampf((ring - off.length()) / 30.0, -1.0, 1.0)).normalized())
	var throws: Object = a.get("throws")  # 던진 돌 (33): 붉은 원 앞에서 멈칫, 안에 있으면 그대로 걸어 나간다
	if throws and bool(throws.get("up")) and is_instance_valid(throws.get("mark")):
		var m := throws.get("mark") as BossMark
		if not m.contains(p.global_position) and (m.contains(p.global_position + along * 34.0) or m.contains(p.global_position + along * 14.0)):
			p.set_move_input(Vector2.ZERO)
			return true
	if off.length() > ring - 15.0 and _went != id and not p.is_dashing() and p.request_dash(along):
		_went = id
	return true
