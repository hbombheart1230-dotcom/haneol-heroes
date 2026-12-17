class_name BossPilsalDodge
extends RefCounted
## 필살이 시험 (BossFrameData.pilsal_*, 12-10 — 셈 막대 대신 피하기): 큰 박자 사슬 = 첫 타(잡기 또는 밀치기, 데이터) → 빠른 두 타 → 마지막 칼.
##   잡기: 사슬 첫 타가 밀치기·끌기가 없고 맞으면, 영웅을 grab_hold초 붙잡고 (HeroKnock.grab: 아무것도 못 함, 무적) throw_px 트인 쪽으로
##     던진 뒤 빠른 두 타를 건너뛰고 곧장 마지막 칼 (회복 = 붙잡기 + 던지기, 사슬은 마지막 칼 앞 칸으로).
##   마지막 칼: 예고 pilsal_final_windup초 (내닫기 읽기로 줄이지 않음), 칠 때까지 reaim_at초 남으면 영웅 지금 자리로 다시 겨눔
##     (일찍 내닫았거나 서 있으면 맞음). 피해는 pilsal_hit_frac (BossFrame.hit_damage).
##   피하기 판정 (무력화 = 피하기): 다시 겨눈 때 영웅 자리가 (다시 겨눈) 칼 영역 안이었고, 친 결과가 EVADED·MISSED
##     (내닫기 무적으로 버팀 또는 내닫아 빠져나감 — EnemyAttackHit)면 성공 → 그로기 (BossFrame.open_break, 금빛 '기세를 꺾었다').
##     그 밖엔 그로기 없음 (맞으면 피해).
## 틀이 없거나 pilsal_dodge가 꺼져 있으면 아무것도 안 함 (노량 등 다른 틀은 그대로).

## 칠 때 − lookback초의 영웅 자리 (Vector2).
const SNAP := &"pilsal_dodge_snap"
## 다시 겨눈 예고 번호 (windup_serial).
const REAIMED := &"pilsal_reaimed"
## 피하기로 무력화를 여는 중 (BossFrame.open_break가 그로기로).
const OPEN := &"pilsal_dodge_open"
## 기록 (시험·시뮬): 피함, 못 피함, 붙잡음.
const OKS := &"pilsal_dodge_ok"
const FAILS := &"pilsal_dodge_fail"
const LAST_OK := &"pilsal_last_ok"
const GRABS := &"pilsal_grabs"
## 그로기 조건 (BossFrameData.pilsal_groggy_need, 12-17 시험): 마지막 칼 예고 중 영웅이 내닫기를 시작한 때 (now_sec) · 직전 틱 내닫는 중이었나.
const DASH_AT := &"pilsal_dash_at"
const WAS_DASH := &"pilsal_was_dash"
## 가: 피한 뒤 이 때(now_sec)까지 우두머리를 치면 그로기. 기록: 받아침 수·딱 맞춤 수·살기만 수.
const ANSWER_BY := &"pilsal_answer_by"
const ANSWERS := &"pilsal_answers"
const JUSTS := &"pilsal_justs"
const SURVIVES := &"pilsal_survives"


static func frame(e: Enemy) -> BossFrameData:
	var f := BossFrame.of(e)
	return f if f and f.pilsal_dodge else null


## d가 이 우두머리 필살 사슬의 마지막 칼인가.
static func final(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null or d.follow_up != null or frame(e) == null:
		return false
	var b := BossBigBeat.of(e)
	return b != null and b.in_chain(d)


## d가 틀 걸린 우두머리 필살 사슬의 마지막 칼인가 (피하기 시험이 꺼진 틀도 — 긴 예고·늦은 다시 겨눔, 메인 12-16 필살 고조).
static func last(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null or d.follow_up != null or BossFrame.of(e) == null:
		return false
	var b := BossBigBeat.of(e)
	return b != null and b.in_chain(d)


## 피하기로 무력화를 여는 중인가 (BossFrame.open_break).
static func opening(e: Enemy) -> bool:
	return e != null and e.has_meta(OPEN)


## 예고 시작 (EnemyActions.on_windup): 마지막 칼이면 예고 길이를 손잡이로, 지난 다시 겨눔·자리 기록을 비운다.
static func on_windup(e: Enemy) -> void:
	var a := e.attack
	if a == null or not last(e, a.data):
		return
	var f := BossFrame.of(e)
	if f.pilsal_final_windup > 0.0:
		a._timer = f.pilsal_final_windup
		a._windup_total = f.pilsal_final_windup
	PilsalThreat.start(e, a._windup_total)  # 겉모습·소리만: 모음 → 정적 → 쿵 (12-17 밤 연구)
	if f.pilsal_dodge and f.pilsal_groggy_need == 3:  # 피하기가 답인 마지막 칼 (와키, 12-17): 매번 '칼끝을 피하라' — 3연 베기와 헷갈리지 않게 이 칼에만
		BigBeatCueView.stagger(e, "칼끝을 피하라", maxf(a._timer, 0.6), 52)
	e.remove_meta(SNAP)
	e.remove_meta(REAIMED)
	e.remove_meta(DASH_AT)
	e.remove_meta(WAS_DASH)
	BossPilsalAnswer.on_final_windup(e)  # 답을 못 했으면 이 칼은 반드시 맞는다 (12-17)


## 매 물리 틱 (BossFrame.tick): 마지막 칼 예고 끝 무렵 늦은 다시 겨눔, 칠 때 − lookback초 영웅 자리 기록.
static func tick(e: Enemy, f: BossFrameData) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or not last(e, a.data):
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return
	var left := a._timer
	var dashing := p.is_dashing()
	if dashing and not bool(e.get_meta(WAS_DASH, false)):
		e.set_meta(DASH_AT, EnemyAttack.now_sec())  # 내닫기 시작 (딱 맞춰 피하기 '나')
	e.set_meta(WAS_DASH, dashing)
	if f.pilsal_reaim_at > 0.0 and left <= f.pilsal_reaim_at and int(e.get_meta(REAIMED, -1)) != a.windup_serial:
		e.set_meta(REAIMED, a.windup_serial)
		BossFrameRead.reaim(e, p)
		if f.pilsal_dodge:
			e.set_meta(SNAP, p.global_position)  # 다시 겨눈 때 자리 (측정 12-10: 칠 때 − 0.25초로 보면 다시 겨눔 뒤 곧장 피한 내닫기를 못 셈)
	elif f.pilsal_dodge and f.pilsal_reaim_at <= 0.0 and left <= f.pilsal_dodge_lookback and not e.has_meta(SNAP):
		e.set_meta(SNAP, p.global_position)  # 다시 겨눔이 꺼졌으면 예전처럼


## 친 뒤 (EnemyActions.on_attack_result 끝): 잡기가 맞았으면 붙잡아 던지고 마지막 칼로, 마지막 칼이면 피하기 판정.
static func on_strike(e: Enemy, r: EnemyAttack.Result) -> void:
	var f := frame(e)
	var a := e.attack if f else null
	var b := BossBigBeat.of(e) if a else null
	if b == null or a.data == null:
		return
	var p := MetaRef.valid(e.target) as Player
	var d := a.data
	if d == b.data.attack and r == EnemyAttack.Result.HIT and grab_like(d) and f.pilsal_grab_hold > 0.0 and p:
		grab(e, p, f, b)
	elif final(e, d):
		judge(e, r, a, p)


## 사슬 첫 타가 잡기인가 (밀치기·끌기가 없는 것 — 밀치기면 그냥 밀고 빠른 두 타로).
static func grab_like(d: EnemyAttackData) -> bool:
	return d.push_distance <= 0.0 and d.pull_distance <= 0.0


## 붙잡아 던진다: 영웅은 hold초 붙잡힘 → 트인 쪽으로 날기. 사슬은 마지막 칼 앞 칸으로 (회복이 끝나면 마지막 칼).
static func grab(e: Enemy, p: Player, f: BossFrameData, b: BossBigBeat) -> void:
	var kd := HeroKnockData.get_default().duplicate() as HeroKnockData
	kd.fly_px = f.pilsal_throw_px
	kd.fly_time = f.pilsal_throw_time
	kd.down_time = 0.0  # 발로 내려선다: 곧장 내닫을 수 있게 (마지막 칼을 피하는 몫)
	kd.rise_invuln = 0.0
	p._recoil_left = 0.0
	p._glide_left = 0.0
	p._walk_vel = Vector2.ZERO
	p.cc_guard.stop_pull()
	p.knock.grab(f.pilsal_grab_hold, open_dir(e, p, f.pilsal_throw_px), kd)
	p.knock.hit_ids[e.get_instance_id()] = true
	var a := e.attack
	var x := b.data.attack
	for i in 8:  # 마지막 칼 앞 칸
		if x == null or x.follow_up == null or x.follow_up.follow_up == null:
			break
		x = x.follow_up
	if x and x.follow_up and x != a.data:
		AttackSwap.relock(a, x, false)  # 큰 박자 잠금은 그대로 걸려 있다
	a._timer = f.pilsal_grab_hold + f.pilsal_throw_time
	a._recover_total = a._timer
	a._skip_follow = false
	e.set_meta(GRABS, int(e.get_meta(GRABS, 0)) + 1)


## 던질 쪽: 우두머리 반대쪽부터 ±45°·±90°·±135° 가운데 걸을 수 있는 곳 안에서 가장 멀리 가는 쪽 (같으면 앞의 것).
static func open_dir(e: Enemy, p: Player, px: float) -> Vector2:
	var away := p.global_position - e.global_position
	away = away.normalized() if away.length_squared() > 1.0 else -p.facing
	var best := away
	var best_room := -1.0
	for deg: float in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
		var dir := away.rotated(deg_to_rad(deg))
		var room := room_along(e, p.global_position, dir, px)
		if room > best_room + 1.0:
			best_room = room
			best = dir
		if room >= px:
			break
	return best


## from에서 dir로 px까지 걸을 수 있는 거리 (전장 사각·걸을 수 있는 곳, 없으면 px).
static func room_along(e: Enemy, from: Vector2, dir: Vector2, px: float) -> float:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return px
	var poly := sp.walk_area
	var n := 8
	for i in range(1, n + 1):
		var at := from + dir * px * float(i) / n
		var out := not WalkArea.contains(poly, at) if poly.size() >= 3 else (sp.arena_rect.has_area() and not sp.arena_rect.has_point(at))
		if out:
			return px * float(i - 1) / n
	return px


## 마지막 칼 판정: 칠 때 − lookback 자리가 영역 안이었고 내닫기로 피했으면 그로기.
static func judge(e: Enemy, r: EnemyAttack.Result, a: EnemyAttack, p: Player) -> void:
	var snap: Variant = e.get_meta(SNAP, null)
	e.remove_meta(SNAP)
	var ok := dodged(r, snap != null and a.contains(snap as Vector2))
	e.set_meta(OKS if ok else FAILS, int(e.get_meta(OKS if ok else FAILS, 0)) + 1)
	e.set_meta(LAST_OK, ok)  # 사슬 끝(BossBigBeat._finish)이 휘청을 걸지 본다
	if GameTime.clock.is_valid():  # 시뮬 기록 (피하기 비율 맞추기)
		print("[vs-dodge] %s %s %s in %s" % ["ok" if ok else "fail", String(p.hero.id) if p and p.hero else "?", EnemyAttack.Result.keys()[r], snap != null and a.contains(snap as Vector2)])
	if not ok:
		return
	var f := frame(e)
	var dash_age := EnemyAttack.now_sec() - float(e.get_meta(DASH_AT, -INF))
	match groggy_after_dodge(f.pilsal_groggy_need if f else 0, dash_age, f.pilsal_just_time if f else 0.0):
		1:  # 가: 받아치기 창
			e.set_meta(ANSWER_BY, EnemyAttack.now_sec() + f.pilsal_answer_time)
			BigBeatCueView.stagger(e, "지금 쳐라!", f.pilsal_answer_time, 56)  # 창 길이만큼만 크게 (Codex 12-17 '0.6초 제한이 안 읽힘')
			if Feedback.instance:
				Feedback.instance.play(&"gugak_buk", 0.0, 1.25)  # 창 열림 북 한 번 (귀로 박자)
			return
		-2:  # 막아냄 (12-17 사용자 '나'): 피하기는 영웅만 살린다 — 먹빛 '막아냈다', 그로기 없음
			e.set_meta(SURVIVES, int(e.get_meta(SURVIVES, 0)) + 1)
			BigBeatCueView.blocked(e)
			return
		-1:  # 나: 일찍 피함 — 살기만
			e.set_meta(SURVIVES, int(e.get_meta(SURVIVES, 0)) + 1)
			BigBeatCueView.stagger(e, "일렀다", 0.6, 28)
			return
	if f and f.pilsal_groggy_need == 2:
		e.set_meta(JUSTS, int(e.get_meta(JUSTS, 0)) + 1)
	open_groggy(e)


## 그로기를 연다 (금빛 '기세를 꺾었다').
static func open_groggy(e: Enemy) -> void:
	e.set_meta(OPEN, true)
	BossBreak.open(e)  # 그로기 (BossFrame.open_break가 OPEN을 본다)
	e.remove_meta(OPEN)
	BigBeatCueView.dodge_success(e)


## 순수: 피한 뒤 무엇을 하나 — 0 곧장 그로기, 1 받아치기 창 열기 (가), -1 살기만 (나: 칠 때 just초보다 일찍 내닫기 시작),
## -2 막아냄 (need 3: '막아냈다'만).
static func groggy_after_dodge(need: int, dash_age: float, just: float) -> int:
	if need == 3:
		return -2
	if need == 1:
		return 1
	if need == 2 and dash_age > just:
		return -1
	return 0


## 맞음 (BossFrame.on_hit): 가 — 받아치기 창 안에 우두머리를 쳤으면 그로기. 창이 지났으면 지운다.
static func on_hit(e: Enemy) -> void:
	if not e.has_meta(ANSWER_BY):
		return
	var by := float(e.get_meta(ANSWER_BY))
	e.remove_meta(ANSWER_BY)
	if EnemyAttack.now_sec() > by:
		e.set_meta(SURVIVES, int(e.get_meta(SURVIVES, 0)) + 1)
		return
	e.set_meta(ANSWERS, int(e.get_meta(ANSWERS, 0)) + 1)
	open_groggy(e)


## 방금 마지막 칼을 못 피했나 (판정이 없었으면 거짓). 한 번 읽으면 지운다.
static func take_failed(e: Enemy) -> bool:
	var r: Variant = e.get_meta(LAST_OK, null)
	e.remove_meta(LAST_OK)
	return r != null and not bool(r)


## 순수 로직: 피했나 (그때 자리가 영역 안 + 내닫기로 피함).
static func dodged(r: EnemyAttack.Result, was_inside: bool) -> bool:
	return was_inside and (r == EnemyAttack.Result.EVADED or r == EnemyAttack.Result.MISSED)  # 내닫기로 빠졌거나 칼 길에서 벗어남
