class_name HeroBadge
extends RefCounted
## 왼쪽 위 구석의 영웅 묶음 (Hud가 그린다, 사용자 선택 (다)): 위에서부터 둥근 초상(HeroData.portrait,
## 지금 모델과 같은 얼굴) + 그 둘레를 도는 공력(경험치) 고리 + 초상에 겹친 경지 도장, 그 아래 체력 띠, 적립한 패와 처치 수,
## 행동 점수 글씨("연타 +2"), 경지가 오르면 "경지 오름"·"패 +1". 위쪽 가운데는 우두머리 띠 전용으로 비운다
## (BossBarDrawer.TOP_FREE), 시간은 톱니 단추 아래 (Hud). 맞으면 초상이 붉게 번쩍·흔들린다.
## 화면 글씨에 외래어를 쓰지 않는다 (레벨 → 경지, 카드 → 패, 보스 → 우두머리).

const R := 50.0  # 초상 반지름
const HP_W := 230.0
const HP_H := 18.0
const POP_TIME := 0.7
const LEVEL_TIME := 1.3
const LEVEL_DROP := 130.0  # 체력 띠에서 "경지 오름" 밑줄까지
const LABELS := {&"combo": "연타", &"evade": "회피", &"counter": "반격", &"charge": "충전"}

var progress: RunProgress
var player: Player
var pops: Array = []
var glint: float = 0.0
var level_t: float = 0.0
var card_pulse: float = 0.0
var hurt_t: float = 0.0
## 막기 하나를 막 쓴 뒤 남은 시간 (그 방패가 톡 커졌다 옅어짐)과 지난 틀까지 막은 횟수.
var guard_t: float = 0.0
var _guard_used: int = 0
## 큰 한 방 맞는 느낌 (BigHitFeelData, 기본 꺼짐): 깎인 몫 남김·흔들림·멈춤.
var big := BigHitFeel.new()
## 낮은 체력 알림 (12-21): 띠 빨강·처음 떨어질 때 한 번 떨림.
var low := LowHpCue.new()
var _last_hp: int = -1
## 초상 원 (가운데 0 기준 꼭짓점과 UV). 처음 그릴 때 한 번 만든다.
var _circle_pts := PackedVector2Array()
var _circle_uvs := PackedVector2Array()


func on_scored(kind: StringName, amount: int) -> void:
	glint = 0.35
	if LABELS.has(kind):
		pops.append(["%s +%d" % [Loc.t(LABELS[kind]), amount], POP_TIME])
		if pops.size() > 3:
			pops.pop_front()


## 경지가 오른 묶음 (EnemyBars가 글 자리를 본다).
static var _risen: WeakRef


## "경지 오름" 두 줄이 지금 차지하는 화면 자리 (안 떠 있으면 빈 자리). 그 자리에 든 적 이름표는 쉰다 (대마도 중장, 12-29).
static func level_box() -> Rect2:
	var b := _risen.get_ref() as HeroBadge if _risen else null
	if b == null or b.level_t <= 0.0 or b.level_wait or FoePairLook.loud():
		return Rect2()
	return Rect2(20.0, ORIGIN.y + R + 18.0 + HP_H + LEVEL_DROP - 50.0, 360.0, 90.0)


func on_level_up(_level: int) -> void:
	_risen = weakref(self)
	level_t = LEVEL_TIME
	card_pulse = 0.6


var _buzz := false  # 위험 진동이 맞음 진동 뒤로 밀려 기다림


func on_cards_used() -> void:
	card_pulse = 0.4


## 같은 자리에 다른 큰 글(구역 이름·우두머리 띠)이 떠 있나 (Hud가 틀마다 정한다). 그동안 "경지 오름"은 차례를 기다린다.
var level_wait := false


## 순수: "경지 오름"의 남은 초. 기다리는 동안은 줄지 않고 처음부터 다시 뜬다. 이미 절반 넘게 보였으면 그만 끝낸다.
static func level_left(left: float, delta: float, wait: bool) -> float:
	if wait:
		return LEVEL_TIME if left > LEVEL_TIME * 0.5 else 0.0
	return maxf(left - delta, 0.0)


func tick(delta: float) -> void:
	glint = maxf(glint - delta, 0.0)
	level_t = level_left(level_t, delta, level_wait)
	card_pulse = maxf(card_pulse - delta, 0.0)
	hurt_t = maxf(hurt_t - delta, 0.0)
	big.tick(delta)
	guard_t = maxf(guard_t - delta, 0.0)
	var pg := player.get_node_or_null(^"Guard") as PlayerGuard if player else null
	if pg and pg.used != _guard_used:
		guard_t = GuardStrokeData.get_default().spent_time if pg.used > _guard_used else 0.0
		_guard_used = pg.used
	for p in pops:
		p[1] -= delta
	pops = pops.filter(func(p: Array) -> bool: return p[1] > 0.0)
	if player and player.health:
		var hp := player.health.current
		if _last_hp >= 0 and hp < _last_hp:
			hurt_t = 0.45
			big.on_hp(_last_hp, hp, player.health.max)
		_last_hp = hp
		var real := delta / maxf(Engine.time_scale, 0.001)  # 타격 멈춤·느려짐과 상관없이 실제 시간
		_buzz = low.tick(real, hp_ratio()) or _buzz
		if _buzz and not HapticPlayer.resting(Feedback.instance):  # 맞음 두 박자를 덮지 않게 그 뒤에 (HurtCueData.rest)
			_buzz = false
			if not player.health.is_dead():
				Haptics.pulse(low.data.low_buzz_ms, low.data.low_buzz_amp)  # '타격 진동' 끔이면 Haptics가 막는다


func hp_ratio() -> float:
	if player == null or player.health == null or player.health.max <= 0:
		return 1.0
	return clampf(float(player.health.current) / float(player.health.max), 0.0, 1.0)


const ORIGIN := Vector2(20 + 50.0, 22 + 50.0)  # 초상 중심 (R = 50)
## 묶음(초상·체력 띠·패·처치 수)의 아래 끝 y. 다른 화면 글이 이 위를 덮지 않게 (조작 안내 띠 등).
const BOTTOM := ORIGIN.y + R + 18.0 + HP_H + 42.0
## 묶음의 오른쪽 끝 x (체력 띠 끝).
const RIGHT := 20.0 + R * 2 + 30.0


func draw(c: CanvasItem, kills: int) -> void:
	var ctr := ORIGIN
	if hurt_t > 0.0:  # 맞음: 흔들림
		ctr += Vector2(sin(hurt_t * 70.0), cos(hurt_t * 55.0)) * 5.0 * (hurt_t / 0.45)
	_draw_portrait(c, ctr)
	var x := 20.0
	var hp_r := Rect2(x, ORIGIN.y + R + 18, R * 2 + 30, HP_H)
	_draw_health(c, hp_r)
	_draw_guard(c)
	if progress == null:
		return
	_draw_cards(c, Vector2(x, hp_r.end.y + 8))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x + 86, hp_r.end.y + 30), Loc.t("처치 %d") % kills, UiStyle.NOTE_PX, UiStyle.PAPER, -1,
		Color(0, 0, 0, 0.7), 4)
	var y := hp_r.end.y + 62.0
	for p in pops:  # 행동 점수: 묶음 아래에서 떠오르며 흐려진다
		var k: float = p[1] / POP_TIME
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, y - (1.0 - k) * 14.0), p[0], UiStyle.NOTE_PX,
			Color(UiStyle.GOLD, minf(k * 2.0, 1.0)), -1, Color(0, 0, 0, 0.7 * k), 4)
		y += 27.0
	if level_t > 0.0 and not level_wait:
		_draw_level_up(c, Vector2(x, hp_r.end.y + LEVEL_DROP))


func _draw_portrait(c: CanvasItem, ctr: Vector2) -> void:
	c.draw_circle(ctr, R + 9.0, UiStyle.LACQUER)
	if progress:  # 공력(경험치) 고리
		c.draw_arc(ctr, R + 5.0, 0.0, TAU, 48, Color(UiStyle.GOLD_DIM, 0.35), 6.0)
		c.draw_arc(ctr, R + 5.0, -PI / 2, -PI / 2 + TAU * progress.xp_ratio(), 48, UiStyle.GOLD, 6.0)
		if glint > 0.0:
			var a := -PI / 2 + TAU * progress.xp_ratio()
			c.draw_circle(ctr + Vector2(cos(a), sin(a)) * (R + 5.0), 6.0 + 10.0 * glint, Color(1, 0.93, 0.6, glint * 1.6))
	var hero := player.hero if player else null
	if hero and hero.portrait:
		_build_circle()
		c.draw_circle(ctr, R, hero.body_color.darkened(0.55))  # 투명한 바탕 자리는 영웅 색으로
		c.draw_set_transform(ctr)  # 원 꼭짓점은 한 번만 만들고 자리만 옮겨 그린다
		c.draw_polygon(_circle_pts, PackedColorArray([Color.WHITE]), _circle_uvs, hero.portrait)
		c.draw_set_transform(Vector2.ZERO)
	else:
		c.draw_circle(ctr, R, hero.body_color if hero else Color(0.3, 0.3, 0.3))
	if hurt_t > 0.0:
		c.draw_circle(ctr, R, Color(UiStyle.SEAL_INK, 0.6 * hurt_t / 0.45))  # 맞음: 먹빛 번쩍
	var show_t := 0.0 if level_wait else level_t  # 글이 기다리면 번쩍도 도장도 함께 기다린다
	if show_t > LEVEL_TIME - 0.45:
		var f := (show_t - (LEVEL_TIME - 0.45)) / 0.45  # 경지 오름: 얼굴은 가리지 않고 테두리만 금빛으로 번쩍
		c.draw_arc(ctr, R + 6.0, 0.0, TAU, 48, Color(1, 0.95, 0.7, f), 6.0 + 10.0 * f)
		c.draw_circle(ctr, R, Color(1, 0.95, 0.7, 0.25 * f))
	c.draw_arc(ctr, R + 9.0, 0.0, TAU, 48, UiStyle.GOLD, 2.5)
	if progress:  # 경지 도장 (초상 오른쪽 아래)
		var pop := 1.0 + 0.35 * clampf((show_t - (LEVEL_TIME - 0.35)) / 0.35, 0.0, 1.0)
		var s := ctr + Vector2(R * 0.72, R * 0.72)
		var rr := 19.0 * pop
		c.draw_circle(s, rr + 2.5, UiStyle.GOLD)
		c.draw_circle(s, rr, UiStyle.SEAL_INK)
		SteppedText.text(c, UiStyle.TITLE_FONT, s + Vector2(-rr, rr * 0.45), str(progress.level), int(24 * pop), Ink.PAPER,
			rr * 2.0, Color(0, 0, 0, 0.0), 0)  # 튀는 동안 크기마다 글자판을 새로 만들지 않게 (폰 멈칫, 끊김 12-05)


func _draw_health(c: CanvasItem, r: Rect2) -> void:
	if player == null or player.health == null:
		return
	# 적 체력 띠와 같은 먹 붓 획 (InkPaint.bar): 한지색 밑칠 + 먹 획 바탕 + 붓끝으로 맺히는 옥빛 획. 빨강은 체력이 낮을 때 띠 안에만 (12-21).
	var st := InkUiStyle.default()
	var fill := low.fill_color(st.hero_fill if hurt_t <= 0.0 else st.hero_hurt_fill, hurt_t > 0.0)  # 낮으면 띠 안만 빨강
	InkPaint.bar(c, r, player.health.percent(), fill, st.bar_back, 4.0, st.bar_under)
	_draw_rally(c, r)
	big.draw(c, r)  # 큰 한 방: 깎인 몫 (꺼져 있으면 아무것도 안 그림)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x + 6, r.end.y - 2), "%d" % player.health.current, UiStyle.NOTE_PX,
		Ink.PAPER, -1, Color(0, 0, 0, 0.85), 5)


## 남은 막기 [남음, 자리 수] (PlayerGuard). 막기가 없으면 [0, 0].
func guard_count() -> Vector2i:
	var g := player.get_node_or_null(^"Guard") as PlayerGuard if player else null
	return Vector2i(g.remaining(), maxi(g.cap(), g.remaining())) if g else Vector2i.ZERO


## 막기: 초상 옆(체력 띠 바로 위)에 작은 붓 방패, 남은 만큼 또렷하게·쓴 자리는 옅게 (숨 고르기에 다시 참). 같은 그림이라 그리기 한 묶음.
func _draw_guard(c: CanvasItem) -> void:
	var n := guard_count()
	var d := GuardStrokeData.get_default()
	if (n.y <= 0 and guard_t <= 0.0) or d.icon == null:
		return
	var k := guard_t / d.spent_time
	for i in maxi(n.y, n.x + 1 if k > 0.0 else 0):  # 덧막기를 쓰면 자리 수도 줄지만 그 방패까지 보인다
		var at := d.icon_at + Vector2(d.icon_gap * (i % d.icon_row), -d.icon_px * (i / d.icon_row))
		var now := k if i == n.x else 0.0  # 막 쓴 방패
		var px := d.icon_px * lerpf(1.0, d.spent_pop, now)
		c.draw_texture_rect(d.icon, Rect2(at - Vector2.ONE * px * 0.5, Vector2.ONE * px), false,
			Color(1, 1, 1, 1.0 if i < n.x else lerpf(d.spent_alpha if i < n.y else 0.0, 1.0, now)))


## 붓 획으로 그릴 가장 짧은 몫 (높이 배): 이보다 짧으면 붓머리가 찌그러지니 먹 번짐 (BigHitFeel·InkPaint.fill_part와 같은 0.8).
const STROKE_MIN_K := 0.8
## 몫 획을 띠 안쪽으로 들이는 위아래 여백(px, BigHitFeel 깎인 몫과 같은 자리).
const CHUNK_INSET := 2.0


## 되찾기 몫 (HeroRally.pool, 광개토 G안 12-13): 지금 체력 끝에서 옅은 옥빛 붓 획 하나 (빨강·금색 아님). 없으면 그리지 않음.
func _draw_rally(c: CanvasItem, r: Rect2) -> void:
	var d: RallyData = player.hero.rally if player.hero else null
	if d == null or not player.rally.active() or player.health.max <= 0:
		return
	var mx := float(player.health.max)
	var x0 := r.position.x + r.size.x * clampf(player.health.current / mx, 0.0, 1.0)
	var x1 := r.position.x + r.size.x * clampf((player.health.current + player.rally.pool) / mx, 0.0, 1.0)
	if x1 - x0 < 1.0:
		return
	var chunk := Rect2(x0, r.position.y + CHUNK_INSET, x1 - x0, r.size.y - CHUNK_INSET * 2.0)
	if chunk.size.x >= chunk.size.y * STROKE_MIN_K:  # 붓 획 (네모 없음)
		c.draw_texture_rect(InkPaint.BAR_FILL, chunk, false, d.color)
	else:  # 아주 짧으면 먹 번짐 (BigHitFeel과 같은 규칙)
		InkPaint.wash_rect(c, chunk, d.color)


func _draw_cards(c: CanvasItem, at: Vector2) -> void:
	var n := progress.pending
	var card := Rect2(at + Vector2(2, -6.0 * card_pulse), Vector2(20, 26))
	c.draw_rect(card.grow(2.0), UiStyle.GOLD if n > 0 else Color(UiStyle.GOLD_DIM, 0.6))
	c.draw_rect(card, Color(Ink.PAPER, 1.0 if n > 0 else 0.5))
	c.draw_rect(Rect2(card.position + Vector2(4, 5), Vector2(12, 11)), Color(UiStyle.SEAL_INK, 0.9 if n > 0 else 0.35))
	UiStyle.text(c, UiStyle.TITLE_FONT, at + Vector2(30, 22), "× %d" % n, 24,
		UiStyle.GOLD if n > 0 else Color(UiStyle.PAPER, 0.6), -1, Color(0, 0, 0, 0.8), 5)


## 판 시작 예열(FxWarmupLayer)이 미리 그릴 글자: [글꼴, 글, px, 테두리 px]. 경지 도장 수·"경지 오름"이 튀며 닿는 단위 크기 모두와
## 아래 안내 줄 (처음 경지가 오를 때 글자판을 새로 만들어 올리느라 폰이 멈칫했다 — S20 한산 첫 경지 오름, 끊김 12-05).
static func warm_texts() -> Array:
	var out: Array = []
	for px in _stepped(24, 1.35):
		out.append([UiStyle.TITLE_FONT, "0123456789", px, 0])
	for px in _stepped(48, 1.25):
		out.append([UiStyle.TITLE_FONT, "경지 오름", px, 7])
	out.append([UiStyle.BODY_FONT, "패 +1 · 다음 숨 고르기에서 고른다", UiStyle.BODY_PX, 4])  # 그리는 곳과 같은 상수로 (12-29 읽기 크기를 키운 뒤 예열만 옛 크기 22·20·16에 남아 있었다)
	var pops := " ".join(PackedStringArray(LABELS.values())) + " +0123456789"
	out.append([UiStyle.BODY_FONT, pops, UiStyle.NOTE_PX, 4])  # 행동 점수 ("연타 +3")
	out.append([UiStyle.BODY_FONT, "처치 0123456789", UiStyle.NOTE_PX, 4])
	out.append([UiStyle.TITLE_FONT, "× 0123456789", 24, 5])  # 패 수
	out.append([UiStyle.BODY_FONT, "0123456789", UiStyle.NOTE_PX, 5])  # 체력 수
	var guard := GuardStrokeData.get_default()
	out.append([UiStyle.TITLE_FONT, Loc.t(guard.word), guard.word_px, guard.word_rim])  # 막은 순간 (GuardStroke)
	return out


## base px를 1~top배로 튀길 때 SteppedText가 쓰는 크기들.
static func _stepped(base: int, top: float) -> Array:
	var out: Array = []
	for px in range(base, int(base * top) + 1):
		var b := SteppedText.base_px(px)
		if not out.has(b):
			out.append(b)
	return out


## 묶음 아래 붓글씨 "경지 오름" + "패 +1 · 다음 숨 고르기에서 고른다" (싸움 한가운데를 가리지 않게 구석 가까이).
func _draw_level_up(c: CanvasItem, at: Vector2) -> void:
	if FoePairLook.loud():  # 협공 외침·깨짐 글이 뜬 동안은 비킨다
		return
	var t := LEVEL_TIME - level_t
	var a := clampf(t / 0.12, 0.0, 1.0) * clampf(level_t / 0.35, 0.0, 1.0)
	a *= TellUnderUi.alpha_for(c, Rect2(at + Vector2(0, -50), Vector2(400, 90)))  # 밑에 적 예고가 있으면 옅게 (12-07, 맞는 순간을 덮지 않게)
	var s := 1.0 + 0.25 * maxf(1.0 - t / 0.18, 0.0)
	SteppedText.text(c, UiStyle.TITLE_FONT, at, "경지 오름", int(48 * s), Color(UiStyle.GOLD, a), -1, Color(0, 0, 0, 0.9 * a), 7)
	UiStyle.text(c, UiStyle.BODY_FONT, at + Vector2(4, 36), "패 +1 · 다음 숨 고르기에서 고른다", UiStyle.BODY_PX, Color(UiStyle.PAPER, a), -1,
		Color(0, 0, 0, 0.8 * a), 4)


func _build_circle() -> void:
	if not _circle_pts.is_empty():
		return
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		_circle_pts.append(d * R)
		_circle_uvs.append(Vector2(0.5, 0.5) + d * 0.5)
