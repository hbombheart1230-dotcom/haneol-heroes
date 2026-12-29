class_name RewardFx
extends Node2D
## 보상 연출 (인장 고르기·탕약): 바닥에 떨어질 때 하늘에서 빛기둥 + 착지 고리,
## 먹을 때 금빛 고리 두 겹 + 사방으로 튀는 빛줄기 + 위로 떠오르는 큰 글자.
## 시간은 실제 초로 흐른다 (고르는 동안 느려진 시간·타격 멈춤과 상관없이 똑같이 보이게).

## 먹을 때: 고리·빛줄기 시간, 글자 시간(초), 빛줄기 수, 글자 크기, 고리 최대 반지름.
@export var burst_time: float = 0.8
@export var text_time: float = 1.5
@export var rays: int = 12
## 기본 글 크기 (예열이 장면 없이 읽는다: 내보낸 앱엔 스크립트 기본값 읽기가 없다).
const TEXT_PX := 44
@export var text_px: int = TEXT_PX
@export var burst_radius: float = 170.0
## 떨어질 때: 빛기둥 높이·폭, 시간.
@export var pillar_height: float = 420.0
@export var pillar_width: float = 46.0
@export var land_time: float = 0.6
## 국악 소리: 일반 보상(떨어질 때·먹을 때) = 없음 (방울은 사용자 37이 뺌), 강화 고르기는 부르는 쪽이 북(일반)·징(큰 변형)을 넘긴다.
## 같은 소리가 이 간격(실제 초)보다 자주 나면 생략 (연속으로 떨어져도 타격음을 덮지 않게).
@export var reward_sfx: StringName = &""
@export var sfx_gap: float = 0.25

var _fx: Array[Dictionary] = []


func _ready() -> void:
	z_index = 7
	process_mode = Node.PROCESS_MODE_ALWAYS


## 판 시작 예열(TextWarm)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: 탕약 "+수·체력 회복"과 hero의 강화 패 이름·첫 줄
## (도장을 고르면 pickup으로 떠오르는 글 — 그 크기·테두리, _draw와 같게).
static func warm_texts(hero: HeroData) -> Array:
	var px := TEXT_PX
	var titles := PackedStringArray(["+0123456789"])
	var subs := PackedStringArray(["체력 회복"])
	if hero:
		for pool: UpgradePool in [hero.upgrade_pool, hero.major_pool]:
			if pool == null:
				continue
			for u: UpgradeDef in pool.upgrades:
				if u:
					titles.append(Loc.t(u.title))
					subs.append(Loc.t(u.description).split("\n")[0])
					subs.append(Loc.t(u.top_description).split("\n")[0] if u.top_description != "" else "")
	return [[UiStyle.TITLE_FONT, " ".join(titles), px, 8], [UiStyle.BODY_FONT, " ".join(subs), int(px * 0.55), 6]]


## 먹었다: pos에서 터지고 title(크게)·sub(작게)가 떠오른다.
func pickup(pos: Vector2, color: Color, title: String, sub: String = "", sfx: StringName = &"_") -> void:
	sound(reward_sfx if sfx == &"_" else sfx)
	if title != "":  # 연달아 고르면 앞의 이름이 같은 자리에 겹친다: 새 글이 뜨면 앞 글은 거둔다 (고리·빛줄기는 그대로)
		for f in _fx:
			if f.kind == "burst" and f.pos.distance_to(pos) < 60.0:
				f.title = ""
	_fx.append({"kind": "burst", "pos": pos, "color": color, "t": 0.0, "dur": maxf(burst_time, text_time),
		"title": title, "sub": sub})


## 바닥에 떨어졌다: 빛기둥이 내려꽂히고 착지 고리가 퍼진다.
func land(pos: Vector2, color: Color) -> void:
	sound(reward_sfx)
	_fx.append({"kind": "land", "pos": pos, "color": color, "t": 0.0, "dur": land_time})


## 보상 소리 (빈 이름이면 없음).
func sound(kind: StringName) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, sfx_gap)


func count() -> int:
	return _fx.size()


func step(real_delta: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		_fx[i].t += real_delta
		if _fx[i].t >= _fx[i].dur:
			_fx.remove_at(i)


func _process(delta: float) -> void:
	if _fx.is_empty():
		return
	step(delta / maxf(Engine.time_scale, 0.001))
	queue_redraw()


func _draw() -> void:
	for f in _fx:
		if f.kind == "burst":
			_draw_burst(f)
		else:
			_draw_land(f)


func _draw_burst(f: Dictionary) -> void:
	var c := to_local(f.pos)
	var col: Color = f.color
	var k := clampf(f.t / burst_time, 0.0, 1.0)
	if k < 1.0:
		var ease := 1.0 - pow(1.0 - k, 3.0)
		if k < 0.2:  # 처음 번쩍
			InkPaint.wash(self, c, 70.0 * (1.0 + k * 3.0), Color(1, 1, 0.9, 0.85 * (1.0 - k / 0.2)))
		InkPaint.ring(self, c, burst_radius * ease + 6.0, Color(col, 1.0 - k))
		var k2 := clampf((f.t - 0.12) / burst_time, 0.0, 1.0)
		if k2 > 0.0:
			InkPaint.ring(self, c, burst_radius * 0.7 * (1.0 - pow(1.0 - k2, 3.0)) + 3.0, Color(Ink.GOLD, 1.0 - k2))
		for i in rays:
			var d := Vector2.from_angle(TAU * i / rays + 0.3)
			var a := c + d * (30.0 + burst_radius * 0.9 * ease)
			var b := c + d * (30.0 + burst_radius * 1.25 * ease)
			InkPaint.tail(self, b, -d, a.distance_to(b) * 1.15, (5.0 * (1.0 - k) + 1.0) * 2.4, Color(Color(1, 0.95, 0.7).lerp(col, 0.4), 1.0 - k))
	var tk := clampf(f.t / text_time, 0.0, 1.0)
	if tk < 1.0 and f.title != "":
		var rise := -70.0 - 90.0 * (1.0 - pow(1.0 - tk, 2.0))
		var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - f.t / 0.15)
		var alpha := clampf((1.0 - tk) / 0.3, 0.0, 1.0)
		draw_set_transform(c + Vector2(0, rise), 0.0, Vector2.ONE * pop)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-220, 0), f.title, text_px, Color(Ink.GOLD, alpha), 440.0,
			Color(0, 0, 0, 0.85 * alpha), 8)
		if f.sub != "":
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(-220, text_px * 0.8), f.sub, int(text_px * 0.55),
				Color(UiStyle.PAPER, alpha), 440.0, Color(0, 0, 0, 0.8 * alpha), 6)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_land(f: Dictionary) -> void:
	var c := to_local(f.pos)
	var col: Color = f.color
	var k := clampf(f.t / land_time, 0.0, 1.0)
	var a := 1.0 - k
	var w := pillar_width * (1.0 - 0.6 * k)
	var top := c - Vector2(0, pillar_height)
	InkPaint.tail(self, top, Vector2.DOWN, c.distance_to(top), w * 2.6, Color(Color(1, 1, 0.9).lerp(col, 0.25), 0.85 * a))  # 빛기둥: 바닥이 굵은 붓 꼬리 (그림은 시작이 가늘다)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.4))  # 바닥에 납작하게 퍼지는 고리
	InkPaint.ring(self, Vector2.ZERO, 30.0 + 110.0 * k + 4.0, Color(col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
