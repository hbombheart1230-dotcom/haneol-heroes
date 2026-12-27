class_name PilsalCounterFill
extends Node2D
## 시마즈 돌진 반격 박자 띠 (12-20 메인 ①, 사용자 "반격을 하게 판이 안깔려 랜덤"): 돌진 다리마다 시마즈 → 돌진 길 끝까지 가운데로
## 먹이 차오른다 (사임당 틀: 붓 그림만, 겹 적게, 한 박자). 뒤는 먹, 붓끝 머리 쪽은 불빛 주황 — 다 찬 순간 길 전체가
## 한지·금빛으로 한 번 번쩍 = 반격 창이 열리는 순간 (3번 단추도 같은 때 빛남, SkillButtonDrawer).
## 가짜 다리(페인트·꺾임)는 같은 빠르기로 오르다 중간에 멎고 머리가 먹으로 마른다 — 다 안 참 = 반격하지 마라.
## 빨강은 예고 모양에 안 씀 (12-17 금·빨강 규칙), 보라 금지 (사임당). 차오름 몫은 PilsalCounterAnswer.fill_k.
## 그리기: 붓 획(STROKE) 6장 (자국·테·몸·색·머리 둘) + 다 찬 번쩍 동안 +1, 멎으면 머리 대신 먹 번짐(SPLAT) 1장.

const INK := Color(0.03, 0.02, 0.02, 0.72)
const FIRE := Color(0.98, 0.55, 0.14, 0.95)
const LIGHT := Color(1.0, 0.9, 0.62, 1.0)
const DRY := Color(0.2, 0.17, 0.15, 0.8)  # 멎은 머리: 마른 먹
const BODY := Color(0.72, 0.36, 0.1, 0.92)  # 찬 몸 (뒤): 짙은 호박 — 먹만이면 어두운 바닥에 묻힘 (astra 1차)
const TRACK := Color(0.93, 0.86, 0.7, 0.38)  # astra 2차: 끝점이 미리 보이게 (0.22 → 0.38)
const HOLD_T := 0.1  # 다 찬 번쩍을 세게 붙잡는 시간 (astra 2차)  # 갈 길: 옅은 한지빛 마른 붓
const W := 30.0  # 먹 획 폭 (띠 반폭 280 안에서 가운데 길로 읽히게)
const FIRE_SHARE := 0.45  # 머리 쪽 이만큼이 불빛 (뒤는 먹)
const FLASH_T := 0.35
const DRY_T := 0.3

var boss: WeakRef


static func make(e: Enemy) -> PilsalCounterFill:
	if GameTime.clock.is_valid() or e.get_parent() == null:  # 시뮬: 그림 없음
		return null
	var v := PilsalCounterFill.new()
	v.boss = weakref(e)
	v.z_index = 3  # 돌진 띠(PilsalRangeView 2) 위
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	return v


func _process(_delta: float) -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not PilsalCounterAnswer.on(e):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not e.has_meta(PilsalCounterAnswer.FILL_FROM) or not PilsalRange.active(e):
		return
	if e.has_meta(PilsalCounterAnswer.MOVE_UNTIL) or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
		return  # 가짜 다리가 내딛는 동안·친 뒤엔 안 그림
	var now := EnemyAttack.now_sec()
	var from_t := float(e.get_meta(PilsalCounterAnswer.FILL_FROM))
	var to_t := float(e.get_meta(PilsalCounterAnswer.FILL_TO))
	var stop := float(e.get_meta(PilsalCounterAnswer.FILL_STOP, 1.0))
	var k := PilsalCounterAnswer.fill_k(now, from_t, to_t, stop)
	if k <= 0.01:
		return
	var c: Vector2 = e.get_meta(PilsalRange.CENTER)
	var dir := (c - e.global_position).normalized() if c.distance_squared_to(e.global_position) > 1.0 else Vector2.DOWN
	var view := PilsalAnswerSpots.view_rect()
	var half := e.body_radius * EnemySprite.look(e) * 0.8
	var a := e.global_position + dir * body_edge(half, PilsalIceSink._tall(e) * BODY_K, dir)  # 몸 그림 끝부터 (몸에 묻히지 않게)
	if view.has_area() and not view.has_point(a):
		a = e.global_position + dir * half
	var reach := e.attack.data.length if e.attack.data and e.attack.data.length > 0.0 else 0.0
	var b := e.global_position + dir * maxf(reach, maxf(e.global_position.distance_to(c) + 60.0, e.global_position.distance_to(a) + MIN_LONG))  # 돌진 길이 끝까지 (12-20 영상: 영웅까지만이면 몸에 가려 짧음)
	b = in_sight(a, b, view)
	var head := a.lerp(b, k)
	var full := stop >= 1.0 and now >= to_t
	var halted := stop < 1.0 and k >= stop - 0.001
	var dry := 0.0
	if halted:  # 멎은 때부터 머리 불빛이 먹으로 마른다
		var t_stop := from_t + (to_t - from_t) * clampf(stop, 0.0, 1.0)
		dry = clampf((now - t_stop) / DRY_T, 0.0, 1.0)
	var ang := (b - a).angle()
	InkPaint.along(self, InkPaint.STROKE, a, b, W * 0.5, TRACK)  # 마른 붓 자국: 남은 길이 (astra 1차 '남은 거리')
	InkPaint.along(self, InkPaint.STROKE, a, head, W * 1.35, INK)  # 먹 (테)
	var fire := FIRE.lerp(DRY, dry)
	InkPaint.along(self, InkPaint.STROKE, a, a.lerp(head, 1.0 - FIRE_SHARE), W * 0.7, BODY.lerp(DRY, dry))  # 몸: 짙은 호박
	InkPaint.along(self, InkPaint.STROKE, a.lerp(head, 1.0 - FIRE_SHARE), head, W * 0.75, fire)  # 색 (머리 쪽)
	if halted:  # 멎음: 머리에 먹이 번져 굳는다
		InkPaint.stamp(self, InkPaint.SPLAT, head, ang, Vector2(W, W) * lerpf(1.2, 2.2, dry), Color(INK, 0.85))
	else:  # 붓끝 머리: 뾰족한 붓 획 (둥근 점 아님, astra 1차)
		InkPaint.stamp(self, InkPaint.STROKE, head - dir * W * 0.5, ang, Vector2(W * 2.4, W * 1.3), Color(INK, 0.8))
		InkPaint.stamp(self, InkPaint.STROKE, head - dir * W * 0.4, ang, Vector2(W * 1.8, W * 0.8), LIGHT)
	if full:  # 빛: 다 찬 순간 길 전체 한지·금빛 한 번, 그 뒤 옅은 금빛이 남는다 (창 열림 동안)
		var u := clampf((now - to_t - HOLD_T) / FLASH_T, 0.0, 1.0)
		InkPaint.along(self, InkPaint.STROKE, a, b, W * lerpf(1.9, 0.8, u), Color(LIGHT, lerpf(0.95, 0.5, u)))


## 순수: 발밑에서 dir 쪽으로 몸 그림이 끝나는 거리. 몸은 발 위로 서 있어 위로 달릴 때는 키만큼 떨어져야 한다 —
## 반지름만 쓰면 위로 차오르는 붓의 앞 절반이 시마즈 몸 위에 겹쳐 안 읽혔다 (33).
static func body_edge(half: float, tall: float, dir: Vector2) -> float:
	if dir.y >= 0.0:
		return half
	return maxf(half, minf(tall / maxf(-dir.y, 0.001), half / maxf(absf(dir.x), 0.001)))


const BODY_K := 0.9  # 그림 키 가운데 몸이 차는 몫


## 순수: 띠 끝을 화면 안으로 — 길이 화면 밖까지 뻗으면 다 찬 순간이 안 보였다 (12-24 영상). 너무 짧아지지는 않게 (MIN_LONG).
const MIN_LONG := 150.0


static func in_sight(a: Vector2, b: Vector2, view: Rect2) -> Vector2:
	if not view.has_area() or view.has_point(b) or not view.has_point(a):
		return b
	var long := a.distance_to(b)
	for i in range(1, 40):
		var q := a.lerp(b, 1.0 - i / 40.0)
		if view.has_point(q) or a.distance_to(q) <= MIN_LONG:
			return q
	return a + (b - a) / long * minf(long, MIN_LONG)
