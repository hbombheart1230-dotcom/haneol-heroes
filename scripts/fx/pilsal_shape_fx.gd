class_name PilsalShapeFx
extends Node2D
## 새 모양 필살의 치는 순간 (12-23 사용자 "그림 붙이는 거 어색해", "너무 다 덩어리들이잖아"): 모양마다 큰 붓 획 하나(PilsalStroke)가 길을 따라
## 그어지고 → 머물고 → 꼬리부터 마른다. 기준 = 시마즈 사지 돌파의 가운데 획. 길은 PilsalShape의 위험한 곳 안에만 — 먹의 바깥 끝이 판정 끝.
##   HALF  물살: 뒤에서 밀려와 살 곳 줄을 따라 휘어 쓸고 간다.
##   LANE  말 떼: 화면을 가로지른다. 대장도 그 띠를 따라 달린다 (RIDE).
##   CROSS 엇갈린 낫: 두 획, 둘째는 한 박자 뒤.
##   POCKET 넘친 못물: 개구리 곁에서 바깥으로 감아 나간다. · FAN 불길: 등 뒤만 빼고 둥글게 쓸어 간다.
## 칠 때 붓끝이 영웅 자리에 오도록 pilsal_blow_early초 먼저 긋기 시작한다 (칠 때 한꺼번에 나타나지 않게).

const TOOK := &"pilsal_shape_took"
const RIDE := &"pilsal_shape_ride"  # 우두머리 meta: 돌진이 끝날 자리 (LANE, EnemyActions)
const CREEP := &"pilsal_shape_creep"
const SWEEP := &"pilsal_shape_sweep"  # 불붙은 칼 휘두름 (PilsalFireSweep) · 눈사태 (SnowSlide) · 가득 채우는 밭 (StrikeField)
const PAPER := &"pilsal_shape_paper"  # FOLD: 접혀 넘어오는 종이 (PilsalPaper)
const RIDE_PX := 460.0
const NEXT := 0.13  # 둘째 낫이 늦는 시간
const SCYTHE_W := 0.8  # 낫 먹 폭 (줄 너비의 몫)
const HALF_W := 360.0  # 물살의 먹 폭
const LANE_FAR := 860.0  # 가로지르는 띠의 끝 (화면 밖)
const EDGE := 26.0  # 줄 앞에 남기는 틈: 갈라진 획 가장자리가 살 곳에 안 닿게
const SLOW := 0.3  # 이보다 일찍 긋기 시작하면 고른 빠르기로 느리게
## 획 그림에서 먹이 찬 폭의 몫과 그 가운데 (그림 높이 몫): 먹을 판정 폭에 맞추고 가운데에 놓으려고 잰 값.
const INK_K := 0.6
const INK_MID := 0.36

var _boss: WeakRef  # 치기 전에만: 필살이 접히면 거둔다


## 굳은 순간 (PilsalRange.tick): 미리 긋는 대장이면 칠 때에 맞춰 긋기를 걸어 둔다. 칠 때 play가 이어받는다.
static func creep(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f and f.pilsal_range_kind == PilsalRange.Kind.FOLD:
		drop(e)
		var paper := PilsalPaper.make(e, f.pilsal_range_lock)
		if paper:
			e.set_meta(PAPER, paper)
		return
	if f and moves(f):
		drop(e)
		e.set_meta(SWEEP, _sweeper(e, f, f.pilsal_range_lock))
		return
	if f == null or f.pilsal_blow_early <= 0.0 or not PilsalShape.made(f.pilsal_range_kind):
		return
	drop(e)
	var v := _make(e, f, maxf(f.pilsal_range_lock - f.pilsal_blow_early, 0.0))
	if v:
		v._boss = weakref(e)
		e.set_meta(CREEP, v)


## 긋던 것을 거둔다 (치기 전에 범위가 걷힘: PilsalRange.clear). 친 뒤의 획은 제 손으로 마른다.
static func drop(e: Enemy) -> void:
	var v := MetaRef.live(e, CREEP) as PilsalShapeFx
	e.remove_meta(CREEP)
	if v:
		v.queue_free()
	var slide := MetaRef.live(e, SWEEP) as SnowSlide
	if slide:
		slide.let_go()
	e.remove_meta(SWEEP)  # 치기 전이면 범위가 걷힌 것을 보고 제 손으로 걷힌다
	var paper := MetaRef.live(e, PAPER) as PilsalPaper
	e.remove_meta(PAPER)
	if paper:
		paper.let_go()  # 이미 친 종이는 제 손으로 걷힌다


static func play(e: Enemy, f: BossFrameData) -> void:
	if f.pilsal_range_kind == PilsalRange.Kind.FOLD:
		var paper := MetaRef.live(e, PAPER) as PilsalPaper
		if paper:
			var p := MetaRef.valid(e.target) as Player
			paper.land(p != null and PilsalRange.inside(PilsalRange.Kind.FOLD, e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), p.global_position, PilsalRange.size_of(e)))
		if e.attack:
			e.set_meta(TOOK, e.attack.windup_serial)
		return
	if moves(f):
		var sweep := MetaRef.live(e, SWEEP)
		if sweep == null:
			sweep = _sweeper(e, f, 0.0)
		if sweep:
			sweep.call(&"strike")
		if e.attack and (f.pilsal_field == null or is_last(e)):
			e.set_meta(TOOK, e.attack.windup_serial)
		return
	var v := MetaRef.live(e, CREEP) as PilsalShapeFx
	e.remove_meta(CREEP)
	if v and not v.is_queued_for_deletion():
		v._boss = null
	else:
		v = _make(e, f, 0.0)
	if v and e.attack:
		e.set_meta(TOOK, e.attack.windup_serial)
	if f.pilsal_range_kind == PilsalRange.Kind.LANE and PilsalRange.active(e) and e.attack and e.attack.data.kind == EnemyAttackData.Kind.CHARGE \
			and BossBigBeat.of(e) and BossBigBeat.of(e).in_chain(e.attack.data):  # 늦은 타(접힌 필살)는 이미 평소 공격: 달리지 않는다
		var way: Vector2 = e.get_meta(PilsalRange.DIR)
		e.set_meta(RIDE, (e.get_meta(PilsalRange.CENTER) as Vector2) + way * RIDE_PX * ride_side(e))
	if v and Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.4)


## 지금 치는 것이 큰 박자 사슬의 마지막 타인가: 늦은 타(접힌 필살) 때는 이미 평소 공격이 걸려 있다.
static func is_last(e: Enemy) -> bool:
	var b := BossBigBeat.of(e)
	return b != null and e.attack.data != null and e.attack.data.follow_up == null and b.in_chain(e.attack.data)


## 이 타의 치는 그림을 이 획이 맡았나: 평소 타격 그림(소용돌이 등)은 위험한 곳 밖에도 떨어져 살 곳이 거짓말이 된다.
static func took(e: Enemy) -> bool:
	return e.attack != null and int(e.get_meta(TOOK, -1)) == e.attack.windup_serial


## 띠를 어느 쪽으로 달리나: 대장이 선 쪽에서 반대쪽으로 (1 = DIR 쪽).
static func ride_side(e: Enemy) -> float:
	return 1.0 if (e.global_position - (e.get_meta(PilsalRange.CENTER) as Vector2)).dot(e.get_meta(PilsalRange.DIR)) <= 0.0 else -1.0


## 제 손으로 움직이는 것이 치는 대장인가 (획 대신).
static func moves(f: BossFrameData) -> bool:
	return f.pilsal_sweep != null or f.pilsal_slide != null or f.pilsal_field != null


## 제 손으로 움직이는 것: 불붙은 칼 휘두름 · 눈사태 · 위험한 곳을 채우는 밭. 굳을 때 만들고 칠 때 strike.
static func _sweeper(e: Enemy, f: BossFrameData, to_strike: float) -> Node2D:
	if f.pilsal_field:
		return StrikeField.start(e, f.pilsal_field, to_strike)
	if f.pilsal_slide:
		return SnowSlide.make(e, f.pilsal_slide, to_strike)
	return PilsalFireSweep.make(e, f.pilsal_sweep, to_strike)


static func _make(e: Enemy, f: BossFrameData, wait: float) -> PilsalShapeFx:
	if not PilsalRange.active(e) or e.get_parent() == null or f.pilsal_blow_stroke == null:
		return null
	var v := PilsalShapeFx.new()
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위 (BossMark와 같은 자리)
	v.global_position = Vector2.ZERO
	var tier := TierLookData.tier(e.data)
	var side := ride_side(e) if f.pilsal_range_kind == PilsalRange.Kind.LANE else 1.0
	for s in strokes(f.pilsal_range_kind, e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), f.pilsal_range_size, side):
		var fx := PilsalStroke.along_path(v, f.pilsal_blow_stroke, s["path"], float(s["w"]), INK_K, INK_MID)
		if fx == null:
			continue
		fx.even = f.pilsal_blow_early > SLOW
		fx.delay = wait + float(s["late"])
		if wait <= 0.0:
			ElementDustFx.along(v, f.pilsal_blow_stroke, fx, tier)
		if f.pilsal_herd and f.pilsal_range_kind == PilsalRange.Kind.LANE:  # 말은 저마다 달리고, 흙먼지 획이 뒤따른다
			PilsalHerd.make(v, f.pilsal_herd, e.get_meta(PilsalRange.CENTER), (e.get_meta(PilsalRange.DIR) as Vector2) * side, PilsalRange.exit_of(e) - EDGE,
				LANE_FAR * 2.0 / f.pilsal_blow_stroke.draw_on, LANE_FAR, wait)
	return v


## 획들의 길 (순수, 시험용): [{path 이은 점, w 먹 폭, late 늦음}]. 먹은 위험한 곳을 넘지 않는다. side = 띠를 달리는 쪽.
static func strokes(kind: int, c: Vector2, dir: Vector2, exit: float, size: float = 0.0, side: float = 1.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var across := dir.orthogonal()
	match kind:
		PilsalRange.Kind.HALF:  # x = 줄 쪽으로, y = 줄을 따라. 뒤에서 비껴 들어와 줄을 따라 쓸고 되말려 나간다
			if across.y < -0.1 or (absf(across.y) <= 0.1 and across.x < 0.0):
				across = -across
			var lip := exit - EDGE - HALF_W * 0.5
			var path := PackedVector2Array()
			for q: Vector2 in [Vector2(-900, -760), Vector2(-430, -640), Vector2(lip - 120, -430), Vector2(lip - 12, -150), Vector2(lip, 120), Vector2(lip - 40, 400), Vector2(lip - 230, 640), Vector2(-620, 780)]:
				path.append(c + dir * q.x + across * q.y)
			out.append({"path": path, "w": HALF_W, "late": 0.0})
		PilsalRange.Kind.LANE:
			var path := PackedVector2Array()
			for q: Vector2 in [Vector2(-LANE_FAR, 14), Vector2(-380, -10), Vector2(120, 12), Vector2(LANE_FAR, -6)]:
				path.append(c + dir * q.x * side + across * q.y)
			out.append({"path": path, "w": exit * 2.0 - EDGE * 2.0, "late": 0.0})
		PilsalRange.Kind.CROSS:
			for i in 2:
				var aim := dir if i == 0 else dir.orthogonal()
				if aim.y < 0.0:
					aim = -aim
				out.append({"path": PackedVector2Array([c - aim * 625.0, c, c + aim * 625.0]), "w": exit * 2.0 * SCYTHE_W, "late": NEXT * i})
		PilsalRange.Kind.POCKET:  # 살 곳 둘레를 감아 나가는 한 획
			var at := c + dir * (exit + size + PilsalShape.POCKET_LONG * 0.5)
			var path := PackedVector2Array()
			for i in 17:
				path.append(at + (-dir).rotated(TAU * 1.5 * i / 16.0 - PI * 0.6) * lerpf(size + 195.0, size + 500.0, i / 16.0))
			out.append({"path": path, "w": 230.0, "late": 0.0})
		PilsalRange.Kind.FAN:  # 등 뒤 한쪽 끝에서 앞을 지나 다른 쪽 끝까지 둥글게
			var tip := c + dir * exit
			var half := PI - deg_to_rad(size) - 0.42
			var path := PackedVector2Array()
			for i in 13:
				path.append(tip + (-dir).rotated(lerpf(-half, half, i / 12.0)) * 270.0)
			out.append({"path": path, "w": 330.0, "late": 0.0})
	return out


func _process(_delta: float) -> void:
	if _boss:
		var e := _boss.get_ref() as Enemy
		if e == null or not PilsalRange.active(e):  # 치기 전에 접혔다
			queue_free()
			return
	if get_child_count() == 0:  # 획이 다 말랐다
		queue_free()
