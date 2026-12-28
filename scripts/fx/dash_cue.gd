class_name DashCue
extends Node2D
## "이쪽으로 내달아라" 화살촉 (29, 읽힘 판 12-24): 내닫기로 푸는 디버프에만, 갈로한 올가미의 화살촉과 같은 크기·빛깔로 영웅 곁에.
## 사슬(와키)·붙잡힘(갈다합)·튕겨 날아감(오이당)에 하나, 심지(소다)에 둘 — 내달을 때마다 하나씩 사라진다.
## 이 넷은 어느 쪽으로 내달아도 풀린다: 손가락이 미는 쪽을 가리키고, 가만히 있으면 대장 반대쪽.
## 튕김(오이당)만 늘 대장 쪽 (33, _want): 12-24에는 글 없이 그렇게 가리켜 "돌아가라는 건가" 하고 헷갈렸고, 이제 글("되돌아 내달아라")이 같은 말을 한다.
## 갈로한·오시와케는 제 그림이 화살촉을 그린다. 두드리기·베기·등지기로 푸는 것에는 붙이지 않는다.
## 뒤에 빠른 붓줄이 따라붙어 쏘아져 나간다 (33, HintRuleData.dash_lines): 걷기가 아니라 내닫기. 그리기 두 번 (붓줄·화살촉, 그림 한 장씩).
## 눈보라(모용희 33)는 걸어서 등지면 넓어진다: 붓줄 없이 천천히 나아가는 화살촉 하나, 늘 바람 가는 쪽. 등지면 거둔다.

const INK := Color(0.07, 0.045, 0.035, 0.9)
const PALE := Color(0.98, 0.94, 0.82, 0.95)
const PX := 84.0
const HEAD_ROOM := 66.0  ## 위를 가리킬 땐 머리를, 아래는 체력 막대를 비켜 더 멀리
const BAR_ROOM := 62.0
const LINE_GAP := 0.12  ## 화살촉 안쪽에 붓줄이 물리는 자리 (화살촉 크기의 몫)
const FLING_BIG := 1.35  ## 날아가는 몸 곁: 짧은 사이라 크게 (12-28 "바닥 그림에 묻힌 잿빛 가시")
const NEXT := 70.0  ## 둘째 화살촉까지
const HZ := 2.2
const FADE := 0.16
const WALK_HZ := 1.1  ## 걷기 화살촉: 쏘지 않고 천천히
const WALK_OUT := Vector2(120.0, 190.0)  ## 걷힌 길로 들어서는 자리: 몸·무기에 안 겹치게
const WALK_STEPS := 2  ## 길을 따라 놓이는 수: 하나면 어디로 가라는지가 흰 눈에 묻혔다

const WIN_RUN := 0.6  ## 풀어낸 뒤 win_time의 이 몫까지 붓결이 영웅을 따라붙고, 그 뒤로 떠난 자리부터 마른다
const WIN_DRY := 2.0  ## 마르는 빠르기 (틀마다 자리 수)

var run: WeakRef
var boss: WeakRef
var hero: WeakRef
var legs: LassoLegs
var look: BossDebuffData
var walk := false  # 걸어서 푸는 것 (눈보라)
var fly := false  # 날아가는 몸 (오이당): 걸린 것이 풀려 사라져도 마저 옅어지는 동안 꼴이 바뀌지 않게 적어 둔다
var hint: HintRule
var _held := 0.0  # 걸린 뒤 흐른 초
var _t := 0.0
var _n := 0
var _way := Vector2.DOWN
var _gone := -1.0
var _broke := 0  # 걸린 때까지 이 대장에게서 풀어낸 수 (BossDebuff.BROKEN): 늘었으면 제 손으로 풀어낸 것
var _win := -1.0  # 풀어낸 뒤 흐른 초 (-1 = 아직)
var _spot := Vector2.ZERO  # 풀어낸 자리 (월드)
var _trail := FlingWind.new()  # 풀어낸 자리에서 영웅까지 따라붙는 붓결


## 걸린 순간 (BossDebuff.land). 화살촉이 없는 디버프거나 이 난이도엔 안 나오면 null.
static func attach(e: Enemy, p: Player, r: Object, b: BossDebuffData = null) -> DashCue:
	var rule := BossDebuff.hint(e)
	if GameTime.clock.is_valid() or e.get_parent() == null or (count(r) <= 0 and not r is Whiteout) or rule.arrow(INF) <= 0.0:
		return null
	var c := DashCue.new()
	c.hint = rule
	c.look = b
	c.run = weakref(r)
	c.boss = weakref(e)
	c.hero = weakref(p)
	c.legs = LassoLegs.new(e)
	c.z_as_relative = false
	c.z_index = (r as Node2D).z_index + 1 if r is Whiteout else 8  # 대장 몸·사슬·연기 위, 예고·맞음 섬광(20) 아래
	c.walk = walks(r)
	c.fly = r is BossFling and not r is BossGrab
	c._n = count(r)
	c._broke = int(e.get_meta(BossDebuff.BROKEN, 0))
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
	if r is PowderSmoke and _held > 0.0 and p.move_input.length_squared() <= 0.04:
		return _way  # 연기는 어느 쪽으로든 헤친다: 대장이 걷는 대로 기울면 겨누는 것처럼 보였다 (12-28)
	if r is BossFling and not r is BossGrab:  # 튕겨 날아갈 때: 날아가는 쪽을 가리키면 "멈춰라"와 어긋나 읽혔다 (12-28 처음 보는 눈 넷). 거슬러, 비틀거리는 대장에게로. 어느 쪽으로 내달아도 풀리는 것은 그대로
		return -way(e.global_position, p.global_position, Vector2.ZERO)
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
		if e and _n > 0 and int(e.get_meta(BossDebuff.BROKEN, 0)) > _broke:  # 내닫는 중에 저절로 끝난 것(심지가 다 탐·대장이 쓰러짐)은 아니다
			_won(e, p)
	if _win >= 0.0:
		_win += delta
		if _win < HintRule.DATA.win_time * WIN_RUN:
			_trail.follow(legs.waist(p))
		else:
			_trail.fade(delta * WIN_DRY)
	if _gone >= 0.0 and _t - _gone > FADE and (_win < 0.0 or _win > HintRule.DATA.win_time):
		queue_free()
		return
	if _gone < 0.0:
		_held += delta  # 풀린 뒤엔 멈춤: 사라지는 사이에 새로 뜨지 않게
		var was := _n
		_n = count(r)
		if was > 0 and _n == 0 and freed(r, p):
			_won(e, p)
	if _gone < 0.0 and (_win < 0.0 or _win > HintRule.DATA.win_time):  # 쏘아져 나가는 동안은 내달은 쪽 그대로 (연기는 다시 덮이면 또 가리킨다)
		var want := _want(e, p, r)
		if _way.dot(want) < 0.3:  # 크게 바뀌면 (던져지는 순간) 휘돌며 엉뚱한 쪽을 가리키지 않게 바로
			_way = want
			_t = 0.0
		else:
			_way = Vector2.from_angle(lerp_angle(_way.angle(), want.angle(), 1.0 - exp(-14.0 * delta)))
	queue_redraw()


## 순수에 가까움: 화살촉이 걷힌 까닭이 영웅의 손인가 (저절로 끝난 것이 아니라).
static func freed(r: Object, p: Player) -> bool:
	return (r as Whiteout).backed() and (r as Whiteout).left >= SlipField.DRY if walks(r) else p.is_dashing()


## 풀어냈다: 한 번만. 남은 글도 걷는다.
func _won(e: Enemy, p: Player) -> void:
	if _win >= 0.0 or HintRule.DATA.win_time <= 0.0:
		return
	_win = 0.0
	if not walk and p.is_dashing() and p.get_dash_direction() != Vector2.ZERO:  # 가리키던 쪽이 아니라 실제로 내달은 쪽으로
		_way = p.get_dash_direction().normalized()
	_spot = legs.waist(p)
	_trail.follow(_spot)
	if e and look:
		if look.win_word != "" and hint.word():
			BigBeatCueView.answer(e, look.word, look.win_word, HintRule.DATA.win_word_time, look.word_px, look.word_y)
		else:
			BigBeatCueView.fold(e, look.word, 0.25)


## 풀어낸 답: 화살촉 하나가 앞으로 쏘아져 나가고, 떠난 자리에서 영웅까지 던져진 몸과 같은 붓결(FlingWind)이 따라붙었다 마른다.
## 굵은 한 획은 못·칼로, 부챗살은 가시·왕관으로 읽혔다 (12-28).
func _draw_win() -> void:
	var w := HintRule.DATA
	var k := clampf(_win / w.win_time, 0.0, 1.0)
	var a := 1.0 - smoothstep(0.5, 1.0, k)
	if not fly:  # 튕겨 나간 몸(오이당)에는 제 붓결이 이미 있다
		_trail.draw(self, PALE, global_position)
	if walk:  # 걸어서 푸는 눈보라: 길을 찾았는데 화살촉이 남으면 더 가라는 말로 읽혔다 (12-28)
		return
	for pass_i in 2:
		var col := INK if pass_i == 0 else PALE
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, to_local(_spot) + _way * (90.0 + w.win_px * ease(k, 0.3)), _way.angle(), Vector2(PX, PX * 0.9) * 1.3 * (1.32 if pass_i == 0 else 1.0), Color(col, col.a * a))


func _draw() -> void:
	var p := hero.get_ref() as Player
	if _win >= 0.0 and _win <= HintRule.DATA.win_time:
		_draw_win()
		return
	if p == null or _n <= 0:
		return
	var k := fmod(_t * (WALK_HZ if walk else HZ), 1.0)
	var a := hint.arrow(_held) * minf(_t / 0.1, 1.0) * lerpf(1.0, 0.75, k) * (1.0 - clampf((_t - _gone) / FADE, 0.0, 1.0) if _gone >= 0.0 else 1.0)
	var go := k if walk else shot(k)
	var out := WALK_OUT if walk else HintRule.DATA.fling_out if fly else HintRule.DATA.dash_out
	var far := lerpf(out.x, out.y, go) + HEAD_ROOM * maxf(-_way.y, 0.0) + BAR_ROOM * maxf(_way.y, 0.0)
	var from := to_local(legs.waist(p))
	var sz := Vector2(PX, PX * 0.9) * (FLING_BIG if fly else 1.0)
	var rim := PALE if fly else INK  # 오이당의 밝은 종이 바닥에서는 흰 화살촉이 묻힌다: 먹 화살촉에 흰 테
	var core := INK if fly else PALE
	for line in PackedVector3Array() if walk else HintRule.DATA.dash_lines:  # 첫 화살촉 뒤에만: 영웅 몸에서 쏘아져 나간 길
		var tail := line.y * go
		if tail < 4.0:
			continue
		var side := _way.orthogonal() * line.x * PX
		var mid := from + _way * (far - PX * LINE_GAP - tail * 0.5) + side
		InkPaint.stamp(self, InkPaint.STROKE, mid, _way.angle() + PI, Vector2(tail + 8.0, line.z + 8.0), Color(rim, rim.a * a))
		InkPaint.stamp(self, InkPaint.STROKE, mid, _way.angle() + PI, Vector2(tail, line.z), Color(core, core.a * a))
	for i in _n * (WALK_STEPS if walk else 1):
		var at := from + _way * (far + NEXT * i)
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, at, _way.angle(), sz * 1.32, Color(rim, rim.a * a))
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, at, _way.angle(), sz, Color(core, core.a * a))
