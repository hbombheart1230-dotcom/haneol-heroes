class_name BossCheckWindows
extends RefCounted
## 무력화 체크를 받아치기 창으로 (BossFrameData.check_window_*, 사용자·메인 12-10 "3 2 1 동안 붙어서 계속 치면 됨" → "마구 치면 풀림"):
##   A 기 모으기가 시작되면 우두머리가 영웅 반대쪽으로 check_backdash_px 뒤로 내닫아 거리를 벌린다 (화면 안으로 꺾음, BossFrameStep 길).
##   B 셈 동안 평소 맞음은 게이지를 안 깎는다. 뒤로 내닫기가 끝난 뒤 영웅이 check_window_reach 안으로 다가오면 우두머리가 칼을 들어 받는다:
##     작은 헛몸짓 + 흰 받아치기 창 check_window_time초 (흰 먹 고리 + 칼 획 BossCounter.cue_flash, 반격 단추 열림). 셈마다 최대
##     check_window_count개, 창 사이 check_window_gap초, 셈 시작 min_at초 뒤부터. 영웅이 안 오면 fallback_at초에 하나.
##     창 안 맞음만 × check_k × check_window_k_mult.
##   잠금: 창 밖에서 일부러 친 맞음(손 탭·기술, 자동 평타 아님)은 다음 창을 잠근다 — 잠긴 창도 열리지만 깎기 0, 흰 신호 대신 먹빛 표시.
##   C 창 밖에서 때리면 (자동 평타 포함) 곧장 욕심 벌 털기 (Brace.punish_now), 창 사이 칸마다 한 번.
## check_window_count가 0이면 아무것도 안 함 (노량 등 지금 규칙). 영웅은 언제든 내닫아 빠질 수 있다 (묶기 없음).

const START := &"check_win_start"
## 연 창 수(이번 셈), 열린 창이 닫히는 판 시각, 마지막 창을 연 판 시각.
const NEXT := &"check_win_next"
const UNTIL := &"check_win_until"
const LAST_OPEN := &"check_win_last"
## 지금 열린 창이 잠긴 창인가, 다음 창을 잠글지.
const LOCKED := &"check_win_locked"
const LOCK_NEXT := &"check_win_lock_next"
## 마지막 창 (열린 판 시각, 닫히는 판 시각, 잠김 1·0) — 낸 때로 판단할 때.
const SPAN := &"check_win_span"
## 지금 창이 깎은 게이지 (창마다 새로, check_window_cap 상한).
const DRAINED := &"check_win_drained"
## 털기를 한 창 사이 칸 번호 (칸마다 한 번).
const PUNISHED := &"check_win_punished"
## 연 창 수·잠긴 창 수·창 안 맞음 수 (시험·시뮬 기록, 판 내내).
const OPENED := &"check_windows_opened"
const LOCKS := &"check_windows_locked"
const HITS := &"check_window_hits"
## 셈 시작 밀치기가 나가는 중: 끝나면 뒤로 내닫고, 그때까지 창을 열지 않는다.
const BACK_PENDING := &"check_win_back_pending"


static func on(f: BossFrameData) -> bool:
	return f != null and f.check_window_count > 0 and not simple(f)


## 무력화 막대 A (check_simple_bar): 흰 창 없이 셈 내내 깎는다. 시뮬 HH_WAKI_SIMPLE=0은 디버그 빌드만 읽는다 (흰 창 비교).
static func simple(f: BossFrameData) -> bool:
	if f == null or not f.check_simple_bar:
		return false
	return not (OS.is_debug_build() and OS.get_environment("HH_WAKI_SIMPLE") == "0")


## 체크 시작 (BossBreakCheck.start): 창 셈을 새로 하고 뒤로 내닫는다.
static func start(e: Enemy, f: BossFrameData) -> void:
	if not on(f):
		return
	stop(e)
	e.set_meta(START, EnemyAttack.now_sec())
	if f.check_shove_attack and Brace.punish_now(e, f, f.check_shove_attack):
		e.set_meta(BACK_PENDING, true)  # 밀친 뒤 (tick) 뒤로 내닫는다
		return
	_backdash(e, f)


static func _backdash(e: Enemy, f: BossFrameData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p and f.check_backdash_px > 0.0:
		var off := backdash(e.global_position, p.global_position, f.check_backdash_px, view_of(e))
		BossFrameStep.dash(e, off, f.check_backdash_speed)


## 체크가 끝났다 (성공·실패·접힘).
static func stop(e: Enemy) -> void:
	for k in [START, NEXT, UNTIL, LAST_OPEN, LOCKED, LOCK_NEXT, PUNISHED, SPAN, DRAINED, BACK_PENDING]:
		e.remove_meta(k)


## 창을 열 때인가 (순수): 셈 elapsed초, 지난 창에서 since초, 연 창 opened개, 영웅 거리 dist, 뒤로 내닫는 중 moving.
static func should_open(elapsed: float, since: float, opened: int, dist: float, moving: bool, f: BossFrameData,
		r: float = -1.0) -> bool:
	if opened >= f.check_window_count or moving or elapsed < f.check_window_min_at or since < f.check_window_gap:
		return false
	return dist <= (r if r > 0.0 else f.check_window_reach) or (opened == 0 and f.check_window_fallback_at > 0.0 and elapsed >= f.check_window_fallback_at)


## 창 거리: max(check_window_reach, 영웅 평타 사거리 + margin). 평타 사거리 = 칼을 안 쓰는 원거리 영웅은 쏘는 거리, 아니면 칼 거리.
static func reach(p: Player, f: BossFrameData) -> float:
	var atk := p.get_node_or_null("AutoAttack") as AutoAttack if p else null
	var d: BasicAttackData = atk.stats() if atk else (p.hero.attack if p and p.hero else null)
	if d == null:
		return f.check_window_reach
	var r := d.ranged_range if d.use_ranged and not d.use_melee else d.melee_range
	return maxf(f.check_window_reach, r + f.check_window_reach_margin)


## 창 하나가 깎는 몫 (BossBreak.chip, 게이지 단위): 이번 창이 이미 깎은 것과 합쳐 게이지 × check_window_cap을 넘지 않게.
## 창이 닫힌 뒤 닿은 것(낸 때 판단)도 그 창 몫 — 다음 창이 열리면 새로.
static func take(e: Enemy, f: BossFrameData, amount: float) -> float:
	if not on(f) or f.check_window_cap <= 0.0:
		return amount
	var done := float(e.get_meta(DRAINED, 0.0))
	var got := clampf(f.check_window_cap * e.poise.gauge_max - done, 0.0, amount)
	e.set_meta(DRAINED, done + got)
	return got


## 매 틱 (BossBreakCheck.tick, 체크 중): 영웅이 다가오면 창을 연다.
static func tick(e: Enemy, f: BossFrameData) -> void:
	if not on(f) or not e.has_meta(START):
		return
	if e.has_meta(BACK_PENDING):
		if e.has_meta(Brace.BEFORE):
			return  # 밀치기 예고·치기 중: 창 없음
		e.remove_meta(BACK_PENDING)
		_backdash(e, f)
		return
	var p := MetaRef.valid(e.target) as Player
	var now := EnemyAttack.now_sec()
	var i := int(e.get_meta(NEXT, 0))
	var dist := e.global_position.distance_to(p.global_position) if p else INF
	var moving := e.has_meta(BossFrameStep.STEP)
	if not should_open(now - float(e.get_meta(START)), now - float(e.get_meta(LAST_OPEN, -INF)), i, dist, moving, f, reach(p, f)):
		return
	var locked := bool(e.get_meta(LOCK_NEXT, false))
	e.remove_meta(LOCK_NEXT)
	e.set_meta(NEXT, i + 1)
	e.set_meta(LAST_OPEN, now)
	e.set_meta(UNTIL, now + f.check_window_time)
	e.set_meta(LOCKED, locked)
	e.set_meta(DRAINED, 0.0)
	e.set_meta(SPAN, Vector3(now, now + f.check_window_time, 1.0 if locked else 0.0))
	e.set_meta(OPENED, int(e.get_meta(OPENED, 0)) + 1)
	if locked:
		e.set_meta(LOCKS, int(e.get_meta(LOCKS, 0)) + 1)
	if f.check_feint_px > 0.0 and p:  # 칼을 들어 받는 작은 헛몸짓 (창이 열린 때를 몸으로)
		var side := 1.0 if i % 2 == 0 else -1.0
		BossFrameStep.dash(e, BossFrameStep.step_dir(p.global_position - e.global_position, side, 0.3) * f.check_feint_px, f.check_feint_speed)
	var fb := Feedback.instance
	if fb and fb.fx:
		if locked:
			lock_mark(e, fb.fx, p, f)  # 잠긴 창: 먹빛 엇갈린 획·흐린 고리
		else:
			BossCounter.cue_flash(e, fb.fx, p, BossCounter.DATA)  # 흰 먹 신호 (금빛 아님)
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p and not locked else null
	if caster:
		caster.open_counter(f.check_window_time)


## 잠긴 창 표시 (시뮬에선 안 그림): 흰 신호와 같은 자리에 먹빛 흐린 고리 + 엇갈린 두 획.
static func lock_mark(e: Enemy, fx: FxLayer, _p: Player, f: BossFrameData) -> void:
	if GameTime.clock.is_valid():
		return
	var d := BossCounter.DATA
	var br := e.body_radius * e.size_mult
	fx.add_ring(e.global_position, br * d.cue_ring_k, d.cue_time, f.check_lock_color)
	var c := e.global_position + Vector2(0, (e.data.sprite_offset.y if e.data else -24.0) * e.size_mult * 0.6)
	var h := br * 0.9
	fx.add_slash(c + Vector2(-h, -h), c + Vector2(h, h), d.cue_glint_width, d.cue_time, f.check_lock_color)
	fx.add_slash(c + Vector2(h, -h), c + Vector2(-h, h), d.cue_glint_width, d.cue_time, f.check_lock_color)


static func window_open(e: Enemy) -> bool:
	return e != null and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 열린 창이 깎을 수 있는 창인가 (열려 있고 잠기지 않음).
static func live(e: Enemy) -> bool:
	return window_open(e) and not bool(e.get_meta(LOCKED, false))


## 체크 동안 이 깎기가 들어가나 (BossBreak.chip): 창 모드가 아니면 늘, 창 모드면 잠기지 않은 창 안에서만.
static func drains(e: Enemy, f: BossFrameData) -> bool:
	return not on(f) or live(e) or released_in(e, f)


## 영웅이 마지막으로 일부러 낸 때 (손 탭, 또는 진행 중인 기술을 낸 때 중 늦은 것). 없으면 -INF.
static func input_at(p: Player) -> float:
	if p == null:
		return -INF
	var t := -INF
	var atk := p.get_node_or_null("AutoAttack") as AutoAttack
	if atk and atk._since_manual < INF:
		t = EnemyAttack.now_sec() - atk._since_manual
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster
	if caster and caster.runs.size() > 0:
		t = maxf(t, caster.cast_at)
	return t


## 창이 닫힌 뒤 닿았지만 잠기지 않은 창 안에서 낸 것인가 (화살·날아가는 기술): 낸 때가 창 안이고 닫힌 뒤 grace초 안.
static func released_in(e: Enemy, f: BossFrameData) -> bool:
	if e == null or not e.has_meta(SPAN):
		return false
	var s: Vector3 = e.get_meta(SPAN)
	return released(s, input_at(MetaRef.valid(e.target) as Player), EnemyAttack.now_sec(), f.check_window_grace)


## 순수: 창 s(열림, 닫힘, 잠김)에 대해 input초에 낸 것이 now초에 닿을 때 창 안 맞음인가.
static func released(s: Vector3, input: float, now: float, grace: float) -> bool:
	return s.z < 0.5 and input >= s.x and input <= s.y and now <= s.y + grace


## 체크 동안 깎기 배율 (창 안 맞음은 × check_window_k_mult).
static func k_mult(f: BossFrameData) -> float:
	if on(f):
		return f.check_window_k_mult
	if not simple(f):
		return 1.0
	var env := OS.get_environment("HH_CHECK_BAR_K") if OS.is_debug_build() else ""  # 시뮬 손잡이 (디버그만)
	return float(env) if env.is_valid_float() else f.check_bar_k_mult


## 영웅이 일부러 친 맞음인가 (손 탭 check_lock_input초 안, 또는 기술 진행 중 — 자동 평타는 아님).
static func deliberate(p: Player, f: BossFrameData) -> bool:
	if p == null:
		return false
	var atk := p.get_node_or_null("AutoAttack") as AutoAttack
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster
	return (atk != null and atk._since_manual <= f.check_lock_input) or (caster != null and caster.runs.size() > 0)


## 체크 중 맞음 (BossFrame.on_hit): 살아 있는 창 안이면 기록, 아니면 (잠긴 창 포함) 일부러 친 것은 다음 창을 잠그고,
## 이 칸에서 처음이면 곧장 털기.
static func on_hit(e: Enemy, f: BossFrameData) -> void:
	if not on(f) or not e.has_meta(START):
		return
	if live(e) or released_in(e, f):  # 창 안, 또는 창 안에서 낸 것이 늦게 닿음 (잠그지도 털지도 않음)
		e.set_meta(HITS, int(e.get_meta(HITS, 0)) + 1)
		return
	if deliberate(MetaRef.valid(e.target) as Player, f):
		e.set_meta(LOCK_NEXT, true)
	var gap := int(e.get_meta(NEXT, 0))  # 창 사이 칸 (0 = 첫 창 앞)
	if int(e.get_meta(PUNISHED, -1)) == gap:
		return
	if Brace.punish_now(e, f):
		e.set_meta(PUNISHED, gap)


## 뒤로 내닫을 거리 벡터 (순수): 영웅 반대쪽에서 ±90도까지 꺾어 본 끝자리 중 화면(view, 여백 60) 안으로 당긴 뒤
## 영웅에게서 가장 먼 것. view가 비면 곧장 반대쪽.
static func backdash(boss: Vector2, hero: Vector2, px: float, view: Rect2) -> Vector2:
	var away := (boss - hero).normalized() if boss.distance_squared_to(hero) > 0.01 else Vector2.UP
	var best := away * px
	var best_d := -1.0
	for deg in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0]:
		var to := EventPlan.clamp_in(boss + away.rotated(deg_to_rad(deg)) * px, view, 60.0)
		var d := to.distance_to(hero)
		if d > best_d + 1.0:
			best_d = d
			best = to - boss
	return best


## 보이는 화면 (월드, 카메라 없으면 빈 Rect2).
static func view_of(e: Enemy) -> Rect2:
	var cam := e.get_viewport().get_camera_2d() if e.is_inside_tree() else null
	if cam == null:
		return Rect2()
	var half := e.get_viewport().get_visible_rect().size / cam.zoom * 0.5
	return Rect2(cam.get_screen_center_position() - half, half * 2.0)
