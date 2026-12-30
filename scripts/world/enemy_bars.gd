class_name EnemyBars
extends Node2D
## 적 머리 위 체력 막대 (설정 "적 체력"). 다친 적만, 보스는 빼고 (보스는 HUD 위쪽 막대).
## 중장은 다치기 전부터 저마다 막대 (사용자 12-24 "중장 셋이 뭉뚱그려져 타게팅이 어렵네"). 12-25 "체력 게이지가 너무 커, 가리지 않게":
## 사용자 12-25 결정: 중장도 졸병·정예와 같은 크기·같은 규칙 (다치면 나타남), 머리 바로 위, 쌓지 않는다. 겨눈 중장만 금빛 테 한 줄, 겹친 나머지는 옅게.
## 사용자 12-25 "중장 피통 잘 안보여": 체력은 모두 빨강, 정예·중장은 짙은 먹 바탕 + 한지 테, 겨눈 중장은 늘 또렷하게 맨 위에 (크기는 그대로).
## 이름은 겨눈 중장만 (작게), 나머지는 처음 나올 때 잠깐만. 영웅이 막대 자리에 서면 막대·이름이 옅어진다.
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다.

@export var width: float = 64.0

const PAD := 3.0
## 여럿일 때 겨누지 않은 중장 · 서로 겹친 막대 · 영웅이 서 있는 자리의 막대 진하기.
const FADED := 0.9
const OVERLAP_FADED := 0.6
const HERO_FADED := 0.6
## 겨눈 중장 막대는 무엇과 겹쳐도 이보다 옅어지지 않는다.
const AIMED_MIN := 0.85
## 영웅이 이름 자리에 설 때 이름 진하기.
const HERO_NAME_FADED := 0.35
## 겨누지 않은 중장 이름: 처음 나온 뒤 이만큼 (ms) 보이고 마지막 NAME_OUT에 걸쳐 사라진다.
const NAME_SHOW_MS := 1500
const NAME_OUT_MS := 400
const SEEN := &"mid_seen_ms"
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
## 이름이 있는 정예 (중장이 아닌 것): 이름은 중장과 같은 규칙 (처음 잠깐, 그 뒤엔 겨눴을 때만).
var _elites: Array[Enemy] = []
## 대장: 막대는 화면 위 띠에 있고, 이름만 여기서 (몸 그림 위, 붉은 예고 테 아래).
var _bosses: Array[Enemy] = []

## 겹(밑칠·바탕·찬 획)마다 그림 한 장이라 모아서 한 번씩: 막대마다 세 번이던 그리기 호출이 통틀어 세 번 (적이 많을 때 끊김).
var _batch := InkBatch.new()
## 정예·중장마다 방금 깎인 자국.
var _chips := BarChips.new()


func _ready() -> void:
	z_index = 5


func _process(_delta: float) -> void:
	queue_redraw()


## 그릴 막대들: [위치, 비율, 정예인지, 중장인지, 겨눈 중장인지, 적].
func bars() -> Array:
	var out: Array = []
	_mids.clear()
	_elites.clear()
	_bosses.clear()
	if not GameSettings.enemy_hp_bars or not is_inside_tree():
		_drop_seats()
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
			continue
		if e.data and e.data.is_boss and EnemyNameTag.shows_name(e) and not EnemyLeap.is_hidden(e):
			_bosses.append(e)
			if not e.has_meta(EnemyNameTag.OVER):
				e.set_meta(EnemyNameTag.OVER, true)
				e.queue_redraw()
		if e.data and (e.data.is_boss or e.data.hide_hp_bar):  # 화면 위 띠가 있다 / 지형처럼 읽히는 것 (목책)
			continue
		var r := float(e.health.current) / maxf(float(e.health.max), 1.0)
		var mid := BossBarOwner.is_mid(e)
		if mid and not EnemyLeap.is_hidden(e):
			_mids.append(e)
			if not e.has_meta(SEEN):
				e.set_meta(SEEN, GameTime.now_ms())
		if not mid and not EnemyLeap.is_hidden(e) and EnemyNameTag.shows_name(e) and e.data != null and e.data.is_elite:
			_elites.append(e)
			if not e.has_meta(SEEN):
				e.set_meta(SEEN, GameTime.now_ms())
		if r >= 1.0:  # 졸병과 같은 규칙: 다치기 전에는 막대 없음 (중장은 이름만)
			continue
		if mid and EnemyLeap.is_hidden(e):
			continue
		out.append([e.global_position, r, e.data != null and e.data.is_elite, mid, e])
	_aim()
	for b: Array in out:
		b[0] += Vector2(0, EnemyNameTag.base_y(b[4])) + _feet(b[4]) - (MetaRef.valid(b[4]) as Enemy).global_position
		var en: Enemy = b[4]
		b[4] = is_same(en, _aimed)
		b.append(en)  # 5: 적 (시안 나가 발밑 호를 그릴 때)
	return out


## 정예·중장의 막대·이름 자리: 그림 머리에서 heavy_bar_lift만큼 위, 화면 위 칸(HUD) 아래 (위가 모자라면 덜 올린다). 쌓지 않는다 (겹치면 옅게 — _alphas).
func _seat_all() -> void:
	var vp := get_viewport()
	var ct := vp.get_canvas_transform() if vp else Transform2D.IDENTITY
	var top := ((vp.get_visible_rect().size.y * HUD_FRAC if vp else 0.0) - ct.origin.y) / maxf(ct.get_scale().y, 0.01) + NAME_ROOM
	var st := InkUiStyle.default()
	var up := st.enemy_bar_height + HEAD_GAP + st.heavy_bar_lift
	for e: Enemy in _mids + _elites:
		var y := maxf(e.global_position.y + GuardIcon.head_top(e, GuardIconData.get_default()) * HEAD_K - up, top) - e.global_position.y
		if absf(float(e.get_meta(EnemyNameTag.TAG_Y, INF)) - y) > 2.0:
			e.set_meta(EnemyNameTag.TAG_Y, y)
			e.queue_redraw()


## 겨눈 중장.
func _aim() -> void:
	if _mids.is_empty():
		_aimed = null
		_seat_all()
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
				a = minf(a, AIMED_MIN if b[4] else HERO_FADED)
		out.append(a)
	return out


func _draw() -> void:
	var st := InkUiStyle.default()
	var list := bars()
	if list.is_empty():
		_draw_names()  # 막대가 없어도 중장 이름은
		return
	var rects: Array[Rect2] = []
	var many := _mids.size() > 1
	for b in list:  # 졸병·정예·중장 모두 같은 크기 (구분은 색과 겨눔 표시로만, 사용자 12-25)
		rects.append(Rect2(b[0] - Vector2(width * 0.5, 0), Vector2(width, st.enemy_bar_height)))
	var alpha := _alphas(list, rects, many)
	_chips.step(list, get_process_delta_time())
	var top := _aimed_on_top(list, rects)
	var rest: Array[int] = []
	for i in list.size():
		if i != top:
			rest.append(i)
	_paint(rest, list, rects, alpha, st, many)
	if top >= 0:
		_paint([top] as Array[int], list, rects, alpha, st, many)
	_draw_names()


## 다른 막대와 겹친 겨눈 중장의 차례 (맨 위에 따로 그린다). 안 겹쳤으면 -1: 함께 모아 그려 그리기 수 그대로.
func _aimed_on_top(list: Array, rects: Array[Rect2]) -> int:
	for i in list.size():
		if list[i][3] and list[i][4]:
			for j in list.size():
				if j != i and rects[i].grow(PAD * 2.0).intersects(rects[j].grow(PAD * 2.0)):
					return i
	return -1


## 막대 묶음 하나: InkPaint.bar와 같은 크기·차례 (밑칠 → 바탕 → 찬 획). 정예·중장은 밑칠 자리에 한지 테(겨눈 중장은 금빛)와 짙은 먹.
func _paint(which: Array[int], list: Array, rects: Array[Rect2], alpha: Array[float], st: InkUiStyle, many: bool) -> void:
	for i in which:
		var r := rects[i]
		if _heavy(list[i]):
			var aimed: bool = many and list[i][3] and list[i][4]
			_add(r.grow_individual(PAD * 3.0, PAD * 2.3, PAD * 3.0, PAD * 2.3), _faded(st.heavy_rim_aimed if aimed else st.heavy_rim, alpha[i]))
			_add(r.grow_individual(PAD * 2.1, PAD * 1.4, PAD * 2.1, PAD * 1.4), _faded(st.heavy_ink, alpha[i]))
		elif st.bar_under.a > 0.0:
			_add(r.grow_individual(PAD * InkPaint.UNDER_GROW, PAD * 1.6, PAD * InkPaint.UNDER_GROW, PAD * 1.6), _faded(st.bar_under, alpha[i]))
	_batch.flush(self, InkPaint.WASH_RECT)
	for i in which:
		_add(rects[i].grow_individual(PAD * 2.0, PAD, PAD * 2.0, PAD), _faded(st.heavy_back if _heavy(list[i]) else st.bar_back, alpha[i]))
	_batch.flush(self, InkPaint.BAR_BACK)
	for i in which:
		var ratio := clampf(list[i][1], 0.0, 1.0)
		if ratio <= 0.0:
			continue
		var chip := _chips.of(list[i][5]) if _heavy(list[i]) else 0.0
		for k in 2 if _heavy(list[i]) else 1:  # 짙은 먹 위에서는 마른 붓 결 사이가 어두워 두 번 칠한다. 같은 그림이라 그리기 수 그대로
			if chip > ratio:  # 방금 깎인 자국
				_add(_part(rects[i], chip), _faded(BossBarDrawer.CHIP, alpha[i]))
			_add(_part(rects[i], ratio), _faded(st.enemy_fill, alpha[i]))
	_batch.flush(self, InkPaint.BAR_FILL)


static func _part(r: Rect2, ratio: float) -> Rect2:
	return Rect2(r.position, Vector2(maxf(r.size.x * ratio, r.size.y * 0.8), r.size.y))


## 정예·중장 막대인지.
static func _heavy(b: Array) -> bool:
	return b[2] or b[3]


## 이름표가 쉬는 때 (12-29): '광폭 · 무적' 글이 대장 몸 위에 떠 있는 동안, "경지 오름"·"막았다" 글이 이름 자리에 떠 있는 동안.
static func name_rests(e: Enemy) -> bool:
	if BossFrenzyRoar.roaring(e) and BossFrenzyMark.word_up():
		return true
	if not e.is_inside_tree():
		return false
	for box: Rect2 in [HeroBadge.level_box(), GuardStroke.word_box()]:
		if box.has_area() and box.intersects(e.get_viewport().get_canvas_transform() * EnemyNameTag.rect(e)):
			return true
	return false


## 쉬는 이름 위의 성질·변종 글(EnemyNameTag.draw가 적에 그린다)도 함께 쉬게 표를 단다. 막대를 끈 설정에서는 적이 스스로 그리는 이름도 (12-29).
func _mark_rests() -> void:
	var named: Array[Enemy] = _bosses + _elites + _mids
	if not GameSettings.enemy_hp_bars and is_inside_tree():
		named.assign(get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(n: Node) -> bool: return n is Enemy and EnemyNameTag.shows_name(n)))
	for e in named:
		var on := name_rests(e)
		if on == e.has_meta(EnemyNameTag.REST):
			continue
		if on:
			e.set_meta(EnemyNameTag.REST, true)
		else:
			e.remove_meta(EnemyNameTag.REST)
		e.queue_redraw()


func _draw_names() -> void:
	_mark_rests()
	for e in _bosses:
		if not e.has_meta(EnemyNameTag.REST):
			EnemyNameTag.draw_name(self, e, _feet(e), e.modulate.a)
	var hero := MetaRef.valid(_elites[0].target) as Player if not _elites.is_empty() else null
	var struck := BossBarOwner.struck_by(hero) if hero else null
	for e in _elites:
		var a := name_alpha(e, is_same(e, struck))
		if a > 0.0 and not e.has_meta(EnemyNameTag.REST):
			EnemyNameTag.draw_name(self, e, _feet(e), a * _hero_name_alpha(e))
	for e in _mids:  # 중장 이름은 여기서 (적 몸 그림 위로): 겨눈 것만 또렷, 나머지는 처음 나올 때 잠깐
		if e != _aimed:
			var a := name_alpha(e, false)
			if a > 0.0 and not e.has_meta(EnemyNameTag.REST):
				EnemyNameTag.draw_name(self, e, _feet(e), a * _hero_name_alpha(e))
	if _aimed and _mids.has(_aimed) and not _aimed.has_meta(EnemyNameTag.REST):
		EnemyNameTag.draw_name(self, _aimed, _feet(_aimed), _hero_name_alpha(_aimed))


## 그려진 발 자리: 들린 땅 위면 그만큼 위 (GwSlabRide). 막대 자리가 올려 그린 머리에서 온 몸(_seat_all)은 벌써 올라 있다.
static func _feet(e: Enemy) -> Vector2:
	return e.global_position - Vector2(0.0, 0.0 if e.has_meta(EnemyNameTag.TAG_Y) else GwSlabRide.surface(e))


## 영웅이 이름 자리에 서면 이름을 옅게.
func _hero_name_alpha(e: Enemy) -> float:
	var hero := MetaRef.valid(e.target) as Player
	return HERO_NAME_FADED if hero and EnemyNameTag.rect(e).grow(10.0).has_point(hero.global_position) else 1.0


## 막대를 끈 설정: 이름은 다시 적이 스스로 그린다 (그때는 정예·중장 이름이 늘 뜬다).
func _drop_seats() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		if n is Enemy and (n.has_meta(EnemyNameTag.TAG_Y) or n.has_meta(EnemyNameTag.OVER)):
			n.remove_meta(EnemyNameTag.TAG_Y)
			n.remove_meta(EnemyNameTag.OVER)
			n.remove_meta(EnemyNameTag.REST)
			(n as Enemy).queue_redraw()


static func _faded(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


func _add(r: Rect2, color: Color) -> void:
	_batch.tex_quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([color, color, color, color]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
