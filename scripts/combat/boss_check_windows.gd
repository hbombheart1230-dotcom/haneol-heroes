class_name BossCheckWindows
extends RefCounted
## 무력화 체크를 받아치기 창으로 (BossFrameData.check_windows, 사용자·메인 12-10 "3 2 1 동안 붙어서 계속 치면 됨"):
##   A 기 모으기가 시작되면 우두머리가 영웅 반대쪽으로 check_backdash_px 뒤로 내닫아 거리를 벌린다 (화면 안으로 꺾음, BossFrameStep 길).
##     셈은 그대로 흐르고 영웅이 다가와야 한다.
##   B 셈 동안 평소 맞음은 게이지를 안 깎는다. check_windows초(셈 시작부터)마다 check_window_time초 흰 받아치기 창이 열리고
##     (흰 먹 고리 + 칼 획 BossCounter.cue_flash, 작은 헛몸짓 check_feint_px, 반격 단추 열림), 그 안의 맞음만 × check_k × check_window_k_mult.
##   C 창 밖에서 때리면 곧장 욕심 벌 털기 (BossFrameGreed.punish_now), 창 사이 한 칸에 한 번.
## check_windows가 비면 아무것도 안 함 (노량 등 지금 규칙). 영웅은 언제든 내닫아 빠질 수 있다 (묶기 없음).

const START := &"check_win_start"
## 다음에 열 창 번호, 열린 창이 닫히는 판 시각.
const NEXT := &"check_win_next"
const UNTIL := &"check_win_until"
## 털기를 한 창 사이 칸 번호 (칸마다 한 번).
const PUNISHED := &"check_win_punished"
## 연 창 수·창 안 맞음 수 (시험·시뮬 기록).
const OPENED := &"check_windows_opened"
const HITS := &"check_window_hits"


static func on(f: BossFrameData) -> bool:
	return f != null and not f.check_windows.is_empty()


## 체크 시작 (BossBreakCheck.start): 창 셈을 새로 하고 뒤로 내닫는다.
static func start(e: Enemy, f: BossFrameData) -> void:
	if not on(f):
		return
	e.set_meta(START, EnemyAttack.now_sec())
	e.set_meta(NEXT, 0)
	e.remove_meta(UNTIL)
	e.remove_meta(PUNISHED)
	var p := MetaRef.valid(e.target) as Player
	if p and f.check_backdash_px > 0.0:
		var off := backdash(e.global_position, p.global_position, f.check_backdash_px, view_of(e))
		BossFrameStep.dash(e, off, f.check_backdash_speed)


## 체크가 끝났다 (성공·실패·접힘).
static func stop(e: Enemy) -> void:
	for k in [START, NEXT, UNTIL, PUNISHED]:
		e.remove_meta(k)


## 매 틱 (BossBreakCheck.tick, 체크 중): 때가 된 창을 연다.
static func tick(e: Enemy, f: BossFrameData) -> void:
	if not on(f) or not e.has_meta(START):
		return
	var i := int(e.get_meta(NEXT, 0))
	if i >= f.check_windows.size() or EnemyAttack.now_sec() - float(e.get_meta(START)) < f.check_windows[i]:
		return
	e.set_meta(NEXT, i + 1)
	e.set_meta(UNTIL, EnemyAttack.now_sec() + f.check_window_time)
	e.set_meta(OPENED, int(e.get_meta(OPENED, 0)) + 1)
	var p := MetaRef.valid(e.target) as Player
	if f.check_feint_px > 0.0 and p:  # 작은 헛몸짓: 영웅 옆으로 한 걸음 (창이 열린 때를 몸으로)
		var side := 1.0 if i % 2 == 0 else -1.0
		BossFrameStep.dash(e, BossFrameStep.step_dir(p.global_position - e.global_position, side, 0.3) * f.check_feint_px, f.check_feint_speed)
	var fb := Feedback.instance
	if fb and fb.fx:
		BossCounter.cue_flash(e, fb.fx, p, BossCounter.DATA)  # 흰 먹 신호 (금빛 아님)
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.open_counter(f.check_window_time)


static func window_open(e: Enemy) -> bool:
	return e != null and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 체크 동안 이 깎기가 들어가나 (BossBreak.chip): 창 모드가 아니면 늘, 창 모드면 창 안에서만.
static func drains(e: Enemy, f: BossFrameData) -> bool:
	return not on(f) or window_open(e)


## 체크 동안 깎기 배율 (창 안 맞음은 × check_window_k_mult).
static func k_mult(f: BossFrameData) -> float:
	return f.check_window_k_mult if on(f) else 1.0


## 체크 중 맞음 (BossFrame.on_hit): 창 안이면 기록, 창 밖이면 이 칸에서 처음일 때 곧장 털기.
static func on_hit(e: Enemy, f: BossFrameData) -> void:
	if not on(f) or not e.has_meta(START):
		return
	if window_open(e):
		e.set_meta(HITS, int(e.get_meta(HITS, 0)) + 1)
		return
	var gap := int(e.get_meta(NEXT, 0))  # 창 사이 칸 (0 = 첫 창 앞)
	if int(e.get_meta(PUNISHED, -1)) == gap:
		return
	if BossFrameGreed.punish_now(e, f):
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
