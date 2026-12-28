class_name BossPresence
extends RefCounted
## 보스 틀 우두머리의 존재감 (BossFrameData '존재감', 12-11): 그림·카메라·시간만 — 판정은 그대로 (군기 크기는 판정도 같이).
## 시뮬(GameTime.clock)에선 그림·시간을 건드리지 않는다.
##   밀치기·끌기가 맞으면 짧은 타격 멈춤 + 화면 흔들림, 끌리는 동안 발자리에 먹 끌린 자국 (붓 획, FxLayer).
##   큰 수(BossMomentum.big) 예고 시작에 카메라 살짝 당김 + 잠깐 느린 시간.
##   세운 것(군기)은 plant_scale배 크기 (본디 색), 세울 때 먹 튐 (붓 획).

static func _live(e: Enemy) -> BossFrameData:
	if GameTime.clock.is_valid() or e == null or not e.is_inside_tree():
		return null
	return BossFrame.of(e)


## 밀치기·끌기가 영웅 p에 걸렸다 (EnemyActions.control).
static func on_control(e: Enemy, d: EnemyAttackData, p: Player) -> void:
	BossFairGate.on_control(e, d)  # 공정함: 끌려온 뒤 못 읽는 수 잠깐 없음 (시뮬에서도)
	var f := _live(e)
	if f == null:
		return
	var fb := Feedback.instance
	if fb and f.control_shake > 0.0:
		fb.add_trauma(f.control_shake, p.global_position - e.global_position)
	if f.control_hit_stop > 0.0:
		GameTime.stop_world(e.get_tree(), f.control_hit_stop, 0.05, 0.0, false, 0.0, &"boss_control_hit")
	if d.kind == EnemyAttackData.Kind.PULL and f.drag_ink_width > 0.0 and p.get_parent() \
			and not (d.debuff and d.debuff.kind == BossDebuffData.Kind.DRAG and d.debuff.palette) \
			and RoadFx.of(e.data.attack_fx if e.data else null, d) == null:  # 길 효과가 끌린 자국을 제 원소로 그린다 (모용희 30 · 갈로한 SoilWake 33): 먹 얼룩을 겹치지 않게
		var t := DragInk.new()
		t.player = p
		t.f = f
		t.left = d.pull_time + f.drag_ink_step
		p.get_parent().add_child(t)


## 예고 시작 (EnemyActions.on_windup).
static func on_windup(e: Enemy) -> void:
	var f := _live(e)
	if f == null or e.attack == null or not BossMomentum.big(e, e.attack.data):
		return
	if not is_equal_approx(f.tell_zoom, 1.0):
		BigBeatCueView.push(f.tell_zoom, f.tell_zoom_in, f.tell_zoom_hold, f.tell_zoom_back)
	if f.tell_slow > 0.0 and f.tell_slow < 1.0 and f.tell_slow_time > 0.0:
		GameTime.stop_world(e.get_tree(), f.tell_slow_time, f.tell_slow, 0.0, false, 0.0, &"boss_tell_slow")


## EnemyFxSet.hits에서 세우는 자리의 터짐을 찾는 열쇠: "기술 이름+세우기".
const PLANT := "+세우기"
## 그 발밑이 어는 둥근 판 (RoadFxData, 이만주 사냥개 33): "기술 이름+언 땅". 반지름 = 몸 반지름 × ICE_K.
const ICE := "+언 땅"
const ICE_K := 2.4


## 세운 것 w (EnemyActions 세우기 뒤): 크기 + 먹 튐 (또는 제 원소 터짐).
static func on_plant(e: Enemy, w: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or w == null:
		return
	w.size_mult *= f.plant_scale
	if GameTime.clock.is_valid():
		return
	var set_fx := e.data.attack_fx if e.data else null
	var burst := BossHitFx.found(set_fx, BossElementFx.move_id(e.attack.data) + PLANT) as BossHitData if set_fx and e.attack and e.attack.data else null
	if burst:
		var run := e.target.global_position - w.global_position if is_instance_valid(e.target) else Vector2.DOWN
		RoadFx.paw(BossHitFx.found(set_fx, BossElementFx.move_id(e.attack.data) + ICE) as RoadFxData, w.global_position, w.body_radius * w.size_mult * ICE_K, run)
	if burst:  # 제 원소로 바닥이 터지며 선다: 먹 별 대신 (모용희 방패 성벽, 30)
		BossHitFx.play(burst, w.global_position, w.body_radius * w.size_mult * 1.5, 0.0, e)
		return
	var n := maxi(f.plant_splash_strokes, 0)
	for i in n:
		var dir := Vector2.from_angle(TAU * (float(i) + VfxRng.f() * f.plant_splash_jitter) / maxf(n, 1))
		var a := w.global_position + dir * f.plant_splash_px * f.plant_splash_start
		Feedback.vfx_stroke(a, a + dir * f.plant_splash_px * VfxRng.range_f(f.plant_splash_len_min, 1.0),
			f.plant_splash_width * VfxRng.range_f(f.plant_splash_width_min, 1.0), f.plant_splash_life, f.plant_splash_color)


## 끌리는 동안 발자리 먹 자국 (붓 획 이음).
class DragInk extends Node:
	var player: Player
	var f: BossFrameData
	var left := 0.0
	var _last := Vector2.INF
	var _gap := 0.0

	func _process(delta: float) -> void:
		left -= delta
		_gap -= delta
		if left <= 0.0 or not is_instance_valid(player):
			queue_free()
			return
		var at := player.global_position
		if _last == Vector2.INF:
			_last = at
		if _gap <= 0.0 and at.distance_to(_last) > f.drag_ink_min_move:
			Feedback.vfx_stroke(_last, at, f.drag_ink_width, f.drag_ink_life, f.drag_ink_color)
			_last = at
			_gap = f.drag_ink_step
