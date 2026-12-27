class_name DashCue
extends Node2D
## "이쪽으로 내달아라" 화살촉 (29, 읽힘 판 12-24): 내닫기로 푸는 디버프에만, 갈로한 올가미의 화살촉과 같은 크기·빛깔로 영웅 곁에.
## 사슬(와키)·붙잡힘(갈다합)·튕겨 날아감(오이당)에 하나, 심지(소다)에 둘 — 내달을 때마다 하나씩 사라진다.
## 이 넷은 어느 쪽으로 내달아도 풀린다: 손가락이 미는 쪽을 가리키고, 가만히 있으면 늘 대장 반대쪽.
## (날아가는 동안 나는 쪽 반대를 가리켜 봤더니 처음 보는 눈 넷 다 "대장에게 돌아가라는 건가" 하고 헷갈렸다, 12-24)
## 갈로한·오시와케는 제 그림이 화살촉을 그린다. 두드리기·베기·등지기로 푸는 것에는 붙이지 않는다.
## 뒤에 빠른 붓줄이 따라붙어 쏘아져 나간다 (33, HintRuleData.dash_lines): 걷기가 아니라 내닫기. 그리기 두 번 (붓줄·화살촉, 그림 한 장씩).
## 눈보라(모용희 33)는 걸어서 등지면 넓어진다: 붓줄 없이 천천히 나아가는 화살촉 하나, 늘 바람 가는 쪽. 등지면 거둔다.

const INK := Color(0.07, 0.045, 0.035, 0.9)
const PALE := Color(0.98, 0.94, 0.82, 0.95)
const PX := 84.0
const HEAD_ROOM := 66.0  ## 위를 가리킬 땐 머리를, 아래는 체력 막대를 비켜 더 멀리
const BAR_ROOM := 62.0
const LINE_GAP := 0.62  ## 화살촉과 붓줄 사이 (화살촉 크기의 몫): 붙으면 삼지창으로 읽혔다 (12-27 처음 보는 눈)
const NEXT := 70.0  ## 둘째 화살촉까지
const HZ := 2.2
const FADE := 0.16
const WALK_HZ := 1.1  ## 걷기 화살촉: 쏘지 않고 천천히
const WALK_OUT := Vector2(120.0, 190.0)  ## 걷힌 길로 들어서는 자리: 몸·무기에 안 겹치게
const WALK_STEPS := 2  ## 길을 따라 놓이는 수: 하나면 어디로 가라는지가 흰 눈에 묻혔다

var run: WeakRef
var boss: WeakRef
var hero: WeakRef
var legs: LassoLegs
var hint: HintRule
var _held := 0.0  # 걸린 뒤 흐른 초
var _t := 0.0
var _n := 0
var _way := Vector2.DOWN
var _gone := -1.0
var _shots := -1  # 잔상을 남긴 마지막 발


## 걸린 순간 (BossDebuff.land). 화살촉이 없는 디버프거나 이 난이도엔 안 나오면 null.
static func attach(e: Enemy, p: Player, r: Object) -> DashCue:
	var rule := BossDebuff.hint(e)
	if GameTime.clock.is_valid() or e.get_parent() == null or (count(r) <= 0 and not walks(r)) or rule.arrow(INF) <= 0.0:
		return null
	var c := DashCue.new()
	c.hint = rule
	c.run = weakref(r)
	c.boss = weakref(e)
	c.hero = weakref(p)
	c.legs = LassoLegs.new(e)
	c.z_as_relative = false
	c.z_index = (r as Node2D).z_index + 1 if r is Whiteout else 8  # 대장 몸·사슬·연기 위, 예고·맞음 섬광(20) 아래
	c._n = count(r)
	c._way = c._want(e, p, r)
	e.get_parent().add_child(c)
	return c


## 순수: 지금 보일 화살촉 수.
static func count(r: Object) -> int:
	if r is PowderSmoke:  # 연기 (시마즈 33): 내달아 헤친 동안에는 거둔다
		return 1 if (r as PowderSmoke).shut() else 0
	if r is Whiteout:
		return 0 if (r as Whiteout).data.lane_px.y <= 0.0 or (r as Whiteout).backed() or (r as Whiteout).left < SlipField.DRY else 1
	if r is BossFuse:
		return (r as BossFuse).left_loops()
	return 1 if r is BossTether or r is BossFling else 0  # BossGrab은 BossFling


## 순수: 걸어서 푸는 것인가 (눈보라). 연기는 내닫기.
static func walks(r: Object) -> bool:
	return r is Whiteout and not r is PowderSmoke


## 지금 가리킬 쪽: 눈보라는 바람 가는 쪽, 붙잡아 던지기는 던질 쪽 하나로 고정 (칸마다 바뀌면 못 믿는다, 12-27), 나머지는 way.
func _want(e: Enemy, p: Player, r: Object) -> Vector2:
	if walks(r):
		return (r as Whiteout).dir
	return (r as BossGrab).aim if r is BossGrab else way(e.global_position, p.global_position, p.move_input)


## 순수: 가리킬 쪽. push = 손가락이 미는 쪽.
static func way(from: Vector2, at: Vector2, push: Vector2) -> Vector2:
	if push.length_squared() > 0.04:
		return push.normalized()
	var off := at - from
	return off.normalized() if off.length_squared() > 1.0 else Vector2.DOWN


## 순수: 한 번 쏘는 진행 k(0~1)에서 나아간 몫. 앞 dash_shot에 거의 다 나가고 끝에 멈춰 선다.
static func shot(k: float) -> float:
	return ease(clampf(k / HintRule.DATA.dash_shot, 0.0, 1.0), 0.35)


func _process(delta: float) -> void:
	_t += delta
	var r := run.get_ref() as Object
	var e := boss.get_ref() as Enemy
	var p := hero.get_ref() as Player
	if p == null:
		queue_free()
		return
	if _gone < 0.0 and (r == null or e == null or (not r is SlipField and BossDebuff.of(e) != r)):
		_gone = _t
	if _gone >= 0.0 and _t - _gone > FADE:
		queue_free()
		return
	if _gone < 0.0:
		_held += delta  # 풀린 뒤엔 멈춤: 사라지는 사이에 새로 뜨지 않게
		_n = count(r)
		var want := _want(e, p, r)
		if _way.dot(want) < 0.3:  # 크게 바뀌면 (던져지는 순간) 휘돌며 엉뚱한 쪽을 가리키지 않게 바로
			_way = want
			_t = 0.0
		else:
			_way = Vector2.from_angle(lerp_angle(_way.angle(), want.angle(), 1.0 - exp(-14.0 * delta)))
		_ghost(p, r)
	queue_redraw()


## 쏠 때마다 제 내닫기 잔상이 그 길로 스쳐 간다: 진짜 내닫기와 같은 그림이라 동작이 읽힌다. 날아가는 몸에는 없다 (자리가 바뀐다).
func _ghost(p: Player, r: Object) -> void:
	var shot_n := int(_t * HZ)
	if shot_n == _shots or _n <= 0 or walks(r) or hint.arrow(_held) < 0.5 or (r is BossFling and not (r is BossGrab and not (r as BossGrab).thrown)):
		return
	_shots = shot_n
	var view := p.get_node_or_null("PlayerView") as PlayerView
	var fx := BodyMotion.ghost_fx(view) if view else null
	if fx:
		for g in HintRule.DATA.dash_ghosts:
			fx.leave_at(p.global_position + _way * g.x, "", Color(PALE, g.y), HintRule.DATA.dash_ghost_life, _way)


func _draw() -> void:
	var p := hero.get_ref() as Player
	if p == null or _n <= 0:
		return
	var walk := walks(run.get_ref() as Object)
	var k := fmod(_t * (WALK_HZ if walk else HZ), 1.0)
	var a := hint.arrow(_held) * minf(_t / 0.1, 1.0) * lerpf(1.0, 0.75, k) * (1.0 - clampf((_t - _gone) / FADE, 0.0, 1.0) if _gone >= 0.0 else 1.0)
	var go := k if walk else shot(k)
	var out := WALK_OUT if walk else HintRule.DATA.dash_out
	var far := lerpf(out.x, out.y, go) + HEAD_ROOM * maxf(-_way.y, 0.0) + BAR_ROOM * maxf(_way.y, 0.0)
	var from := to_local(legs.waist(p))
	var sz := Vector2(PX, PX * 0.9)
	for line in PackedVector3Array() if walk else HintRule.DATA.dash_lines:  # 첫 화살촉 뒤에만: 영웅 몸에서 쏘아져 나간 길
		var tail := line.y * go
		if tail < 4.0:
			continue
		var side := _way.orthogonal() * line.x * PX
		var mid := from + _way * (far - PX * LINE_GAP - tail * 0.5) + side
		InkPaint.stamp(self, InkPaint.STROKE, mid, _way.angle() + PI, Vector2(tail + 8.0, line.z + 8.0), Color(INK, INK.a * a))
		InkPaint.stamp(self, InkPaint.STROKE, mid, _way.angle() + PI, Vector2(tail, line.z), Color(PALE, PALE.a * a))
	for i in _n * (WALK_STEPS if walk else 1):
		var at := from + _way * (far + NEXT * i)
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, at, _way.angle(), sz * 1.32, Color(INK, INK.a * a))
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, at, _way.angle(), sz, Color(PALE, PALE.a * a))
