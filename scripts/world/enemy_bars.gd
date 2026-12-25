class_name EnemyBars
extends Node2D
## 적 머리 위 체력 막대 (설정 "적 체력"). 다친 적만, 보스는 빼고 (보스는 HUD 위쪽 막대).
## 중장은 다치기 전부터 저마다 막대 (사용자 12-24 "중장 셋이 뭉뚱그려져 타게팅이 어렵네"). 12-25 "체력 게이지가 너무 커, 가리지 않게":
## 짧고 가늘게 (몸 너비 절반쯤, 4.5px) 머리 바로 위에, 쌓지 않는다. 겨눈 것만 금빛 테 한 줄, 나머지는 옅게, 서로 겹치면 더 옅게.
## 이름은 겨눈 중장만 (작게), 나머지는 처음 나올 때 잠깐만. 영웅이 막대 자리에 서면 막대·이름이 옅어진다.
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다.

@export var width: float = 64.0

const PAD := 3.0
## 중장 막대 (px): 길이·굵기·둘레 여백. 여럿일 때 겨누지 않은 중장 · 서로 겹친 막대 · 영웅이 서 있는 자리의 진하기.
@export var mid_length: float = 60.0
@export var mid_thick: float = 4.5
@export var mid_pad: float = 1.2
const FADED := 0.7
const OVERLAP_FADED := 0.3
const HERO_FADED := 0.35
## 겨누지 않은 중장 이름: 처음 나온 뒤 이만큼 (ms) 보이고 마지막 NAME_OUT에 걸쳐 사라진다.
const NAME_SHOW_MS := 1500
const NAME_OUT_MS := 400
const SEEN := &"mid_seen_ms"
## 시안 (사용자가 고른 뒤 하나만 남긴다): 0 = 가 (머리 위 가는 막대), 1 = 나 (발밑 그림자 가장자리의 얇은 호).
static var style := 0
const RIM := Color(1.0, 0.86, 0.42)
## 막대 아랫변과 그림 머리 사이 (px), 그림 칸 위 끝 → 진짜 머리 (3D 그림 칸은 머리 위가 비어 있다).
const HEAD_GAP := 4.0
const HEAD_K := 0.76
## 화면 위 이 몫은 HUD (체력 띠·물결 줄): 이름이 그 아래에 남게. 이름 줄 높이와 겹친 막대 사이 (px).
const HUD_FRAC := 0.132
const NAME_ROOM := 24.0
## 적에게 다는 표: 이름표 진하기 (없으면 1).
const DIM := &"name_dim"

var _aimed: Enemy
var _mids: Array[Enemy] = []

## 겹(밑칠·바탕·찬 획)마다 그림 한 장이라 모아서 한 번씩: 막대마다 세 번이던 그리기 호출이 통틀어 세 번 (적이 많을 때 끊김).
var _batch := InkBatch.new()


func _ready() -> void:
	z_index = 5


func _process(_delta: float) -> void:
	queue_redraw()


## 그릴 막대들: [위치, 비율, 정예인지, 중장인지, 겨눈 중장인지, 적].
func bars() -> Array:
	var out: Array = []
	_mids.clear()
	if not GameSettings.enemy_hp_bars or not is_inside_tree():
		_drop_seats()
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
			continue
		if e.data and (e.data.is_boss or e.data.hide_hp_bar):  # 화면 위 띠가 있다 / 지형처럼 읽히는 것 (목책)
			continue
		var r := float(e.health.current) / maxf(float(e.health.max), 1.0)
		var mid := BossBarOwner.is_mid(e)
		if mid and not EnemyLeap.is_hidden(e):
			_mids.append(e)
			if not e.has_meta(SEEN):
				e.set_meta(SEEN, GameTime.now_ms())
		if r >= 1.0 and not mid:
			continue
		if mid and EnemyLeap.is_hidden(e):
			continue
		out.append([e.global_position, r, e.data != null and e.data.is_elite, mid, e])
	_aim()
	for b: Array in out:
		b[0] += Vector2(0, EnemyNameTag.base_y(b[4]))
		var en: Enemy = b[4]
		b[4] = is_same(en, _aimed)
		b.append(en)  # 5: 적 (시안 나가 발밑 호를 그릴 때)
	return out


## 중장들의 막대·이름 자리: 그림 머리 바로 위, 화면 위 칸(HUD) 아래. 쌓지 않는다 (겹치면 옅게 — _alphas).
func _seat_all() -> void:
	var vp := get_viewport()
	var ct := vp.get_canvas_transform() if vp else Transform2D.IDENTITY
	var top := ((vp.get_visible_rect().size.y * HUD_FRAC if vp else 0.0) - ct.origin.y) / maxf(ct.get_scale().y, 0.01) + NAME_ROOM
	for e: Enemy in _mids:
		var y := maxf(e.global_position.y + GuardIcon.head_top(e, GuardIconData.get_default()) * HEAD_K - mid_thick - HEAD_GAP, top) - e.global_position.y
		if absf(float(e.get_meta(EnemyNameTag.TAG_Y, INF)) - y) > 2.0:
			e.set_meta(EnemyNameTag.TAG_Y, y)
			e.queue_redraw()


## 겨눈 중장.
func _aim() -> void:
	if _mids.is_empty():
		_aimed = null
		return
	var p := MetaRef.valid(_mids[0].target) as Player
	_aimed = BossBarOwner.mid(_mids, BossBarOwner.struck_by(p) if p else null, _aimed if is_instance_valid(_aimed) else null,
		p.global_position if p else Vector2.ZERO)
	_seat_all()


## 겨누지 않은 중장 이름의 진하기: 처음 나온 뒤 잠깐 (겨눈 것은 늘 1).
static func name_alpha(e: Enemy, aimed: bool) -> float:
	if aimed:
		return 1.0
	var age := GameTime.now_ms() - int(e.get_meta(SEEN, 0))
	return clampf(float(NAME_SHOW_MS + NAME_OUT_MS - age) / float(NAME_OUT_MS), 0.0, 1.0)


## 막대마다 진하기: 겨누지 않은 중장 (여럿일 때) · 다른 중장 막대와 겹침 · 영웅이 그 자리에 섬.
func _alphas(list: Array, rects: Array[Rect2], many: bool) -> Array[float]:
	var out: Array[float] = []
	var hero := MetaRef.valid(_mids[0].target) as Player if not _mids.is_empty() else null
	for i in list.size():
		var b: Array = list[i]
		var a := 1.0
		if b[3]:
			if many and not b[4]:
				a = FADED
				for j in list.size():
					if j != i and list[j][3] and rects[i].intersects(rects[j]):
						a = OVERLAP_FADED
						break
			if hero and rects[i].grow(14.0).has_point(hero.global_position):
				a = minf(a, HERO_FADED)
		out.append(a)
	return out


func _draw() -> void:
	var st := InkUiStyle.default()
	var list := bars()
	if list.is_empty():
		return
	var rects: Array[Rect2] = []
	var many := _mids.size() > 1
	for b in list:
		if b[3]:
			rects.append(Rect2(b[0] - Vector2(mid_length * 0.5, 0), Vector2(mid_length, mid_thick)))
		else:
			rects.append(Rect2(b[0] - Vector2(width * (1.4 if b[2] else 1.0) * 0.5, 0), Vector2(width * (1.4 if b[2] else 1.0), st.enemy_bar_height)))
	var alpha := _alphas(list, rects, many)
	if style == 1:
		_draw_arcs(list, st, alpha)
	# InkPaint.bar와 같은 크기·색·차례 (밑칠 → 바탕 → 찬 획)
	if st.bar_under.a > 0.0:
		for i in rects.size():
			if style == 1 and list[i][3]:
				continue
			var pad := mid_pad if list[i][3] else PAD
			var r := rects[i]
			_add(r.grow_individual(pad * InkPaint.UNDER_GROW, pad * 1.6, pad * InkPaint.UNDER_GROW, pad * 1.6), _faded(st.bar_under, alpha[i]))
			if many and list[i][3] and list[i][4]:  # 겨눈 중장: 금빛 테 한 줄 (같은 밑칠 묶음, 그리기 수 그대로)
				_add(r.grow_individual(pad * 3.0, pad * 2.4, pad * 3.0, pad * 2.4), RIM)
		_batch.flush(self, InkPaint.WASH_RECT)
	for i in rects.size():
		if style == 1 and list[i][3]:
			continue
		var pad := mid_pad if list[i][3] else PAD
		_add(rects[i].grow_individual(pad * 2.0, pad, pad * 2.0, pad), _faded(Color(st.bar_back, 1.0) if list[i][3] else st.bar_back, alpha[i]))
	_batch.flush(self, InkPaint.BAR_BACK)
	for i in rects.size():
		if style == 1 and list[i][3]:
			continue
		var ratio := clampf(list[i][1], 0.0, 1.0)
		if ratio > 0.0:
			var r := rects[i]
			_add(Rect2(r.position, Vector2(maxf(r.size.x * ratio, r.size.y * 0.8), r.size.y)), _faded(st.elite_fill if list[i][2] else st.enemy_fill, alpha[i]))
	_batch.flush(self, InkPaint.BAR_FILL)
	for e in _mids:  # 중장 이름은 여기서 (적 몸 그림 위로): 겨눈 것만 또렷, 나머지는 처음 나올 때 잠깐
		if e != _aimed:
			var a := name_alpha(e, false)
			if a > 0.0:
				EnemyNameTag.draw_name(self, e, e.global_position, a * _hero_name_alpha(e))
	if _aimed and _mids.has(_aimed):
		EnemyNameTag.draw_name(self, _aimed, _aimed.global_position, _hero_name_alpha(_aimed))


## 영웅이 이름 자리에 서면 이름을 옅게.
func _hero_name_alpha(e: Enemy) -> float:
	var hero := MetaRef.valid(e.target) as Player
	return HERO_FADED if hero and EnemyNameTag.rect(e).grow(10.0).has_point(hero.global_position) else 1.0


## 시안 나: 막대를 머리 위가 아니라 발밑 그림자 가장자리의 얇은 호로 (몸을 안 가림). 바탕 호 위에 찬 만큼 채움, 겨눈 것은 금빛 테.
func _draw_arcs(list: Array, st: InkUiStyle, alpha: Array[float]) -> void:
	for pass_i in 3:  # 0 바탕(+금빛 테) · 1 찬 획
		for i in list.size():
			var b: Array = list[i]
			if not b[3]:
				continue
			var e: Enemy = b[5]
			var rx := maxf(e.body_radius * EnemySprite.look(e) * 1.3, 30.0)
			var c := e.global_position + Vector2(0, rx * 0.12)
			var ratio := clampf(b[1], 0.0, 1.0)
			var color := Color(st.bar_back, 1.0)
			var thick := mid_thick * 1.6  # 발밑 호는 바닥 위라 막대보다 조금 굵게
			var frac := 1.0
			if pass_i == 0:
				if not (_mids.size() > 1 and b[4]):
					continue
				color = RIM
				thick = mid_thick * 1.6 + mid_pad * 3.5
			elif pass_i == 2:
				color = st.elite_fill if b[2] else st.enemy_fill
				frac = ratio
			_arc_strip(c, rx, rx * 0.4, frac, thick, _faded(color, alpha[i]))
		_batch.flush(self, InkPaint.BAR_BACK if pass_i < 2 else InkPaint.BAR_FILL)


func _arc_strip(c: Vector2, rx: float, ry: float, frac: float, thick: float, color: Color) -> void:
	var n := 14
	var a0 := PI * 0.12
	var a1 := PI * 0.88
	var end := lerpf(a0, a1, frac)
	var steps := maxi(ceili(n * frac), 1)
	for k in steps:
		var t0 := lerpf(a0, end, float(k) / steps)
		var t1 := lerpf(a0, end, float(k + 1) / steps)
		var p0 := c + Vector2(cos(t0) * rx, sin(t0) * ry)
		var p1 := c + Vector2(cos(t1) * rx, sin(t1) * ry)
		var n0 := Vector2(cos(t0) * ry, sin(t0) * rx).normalized() * thick * 0.5
		var n1 := Vector2(cos(t1) * ry, sin(t1) * rx).normalized() * thick * 0.5
		var u0 := float(k) / steps  # 그림은 호 전체에 한 번 (조각마다 되풀이하면 끊겨 보인다)
		var u1 := float(k + 1) / steps
		_batch.tex_quad(PackedVector2Array([p0 - n0, p1 - n1, p1 + n1, p0 + n0]), PackedColorArray([color, color, color, color]),
			PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]))


## 막대를 끈 설정: 이름은 다시 적이 스스로 그린다.
func _drop_seats() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if n is Enemy and n.has_meta(EnemyNameTag.TAG_Y):
			n.remove_meta(EnemyNameTag.TAG_Y)
			(n as Enemy).queue_redraw()


static func _faded(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


func _add(r: Rect2, color: Color) -> void:
	_batch.tex_quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([color, color, color, color]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
