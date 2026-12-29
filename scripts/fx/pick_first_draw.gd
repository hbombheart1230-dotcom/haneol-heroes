class_name PickFirstDraw
extends Node2D
## 처음 그리는 틀의 멈칫을 판 시작 때 미리 (34 폰 기록, 끊김 12-28): 적 몸 그림(시트)과 패 고르기 그림(변형·짝패 제 그림, 패 그림)은
## FxWarmup이 따라가지 않아(몸 그림은 "장면이 이미 그린다") 처음 화면에 나오는 틀에 rest 200~450ms가 났다 — 요동 1.8초·2.5초(적 첫 등장),
## 패 고르기가 처음 뜰 때(변형 손). 숨은 작은 화면(FxWarmup.hide_in_view)에 한 틀 몇 장씩만 4×4px로 그려 그 첫 사용을 치른다.
## 그림의 질·크기는 그대로, 판 시작 때 그리기만 늘어난다.

## 한 틀에 처음 그리는 그림 수 (한 틀에 몰리지 않게).
const PER_FRAME := 3
## 숨은 화면(256px) 가운데가 원점 (_process): 화면 밖은 그리기에서 빠지므로 모두 안쪽에.
const CARD := Rect2(-12, -16, 24, 32)
const GRID_FROM := Vector2(-120, -120)
const GRID_COLS := 40
const GRID_STEP := 6.0

var _pics: Array[Texture2D] = []
var _forms: Array[UpgradeDef] = []
var _build: RunBuild  # 기술 그림을 쓰는 변형·짝패도 같은 길로 (제 그림 없는 패)
var _at := 0
var _form_at := 0
## 한 틀에 그리는 변형·짝패 수.
const FORMS_PER_FRAME := 2
## HeroWarmAhead: 쉴 때인지, 그린 것을 WarmMarks에 적을지.
var _rest := Callable()
var _mark := false
var _ready_to_draw := false  # 가운데로 옮긴 뒤부터 (첫 틀 앞의 그리기는 화면 밖이라 잘린다: 그린 것으로 세지 않는다)
## 바로 앞 틀에 그린 그림 이름 (최대 셋): 느린 틀 기록(FrameLogExtra first_pics)이 읽는다. 다 그리면 비운다.
static var drawn := PackedStringArray()


## 이번 판에 나올 적 그림과 영웅의 패 그림. 할 일이 없으면 만들지 않는다.
static func run(parent: Node, hero: HeroData) -> void:
	if not FxWarmup.enabled or parent == null or FxWarmup.skip.has("draw"):
		return
	_start(parent, hero, SheetPreload.live_textures())


## 전장 목록에서 영웅의 패 그림만 미리 (HeroWarmAhead).
static func ahead(parent: Node, hero: HeroData, rest: Callable) -> void:
	_start(parent, hero, [], rest)


static func _start(parent: Node, hero: HeroData, foes: Array[Texture2D], rest := Callable()) -> void:
	var n := PickFirstDraw.new()
	n._rest = rest
	n._mark = rest.is_valid()
	n._pics = foes
	n._pics.append_array(card_pictures(hero))
	n._pics.assign(n._pics.filter(func(t: Texture2D) -> bool: return not WarmMarks.has(t)))
	n._forms.assign(special_cards(hero).filter(func(u: UpgradeDef) -> bool: return not WarmMarks.has(u)))
	n._build = RunBuild.new()
	n._build.hero = hero
	if n._pics.is_empty() and n._forms.is_empty():
		n.free()
		return
	FxWarmup.hide_in_view(parent, n)


## 영웅 패 풀의 그림: 일반 패 그림과 변형·짝패의 제 그림 (36: 제 그림이 여섯까지 늘어, 마지막 틀에 몰리지 않게 여기서 한 틀 몇 장씩).
static func card_pictures(hero: HeroData) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var own := FormPairUiData.get_default().art
	if hero == null:
		return out
	for pool: UpgradePool in [hero.upgrade_pool, hero.major_pool]:
		for u in pool.upgrades if pool else ([] as Array[UpgradeDef]):
			if u.icon != null and not out.has(u.icon):
				out.append(u.icon)
			if FormPairArt.special(u) and own.get(u.id) != null:
				out.append(own[u.id] as Texture2D)
	return out


## 변형·짝패 (FormPairArt.draw가 다각형으로 그리는 패).
static func special_cards(hero: HeroData) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = []
	if hero == null:
		return out
	for pool: UpgradePool in [hero.upgrade_pool, hero.major_pool]:
		for u in pool.upgrades if pool else ([] as Array[UpgradeDef]):
			if FormPairArt.special(u):
				out.append(u)
	return out


func _process(_dt: float) -> void:
	var vp := get_viewport()
	if vp is SubViewport:  # FxWarmupLayer와 같이 가운데에 둔다 (화면 밖은 그리기에서 빠진다)
		position = Vector2(vp.size) * 0.5
	if _rest.is_valid() and _rest.call():
		return
	if _at >= _pics.size() and _form_at >= _forms.size():
		drawn = PackedStringArray()
		get_parent().queue_free()  # 숨은 화면째 지운다
		return
	_ready_to_draw = true
	queue_redraw()


func _exit_tree() -> void:
	drawn = PackedStringArray()


func _draw() -> void:
	if not _ready_to_draw or (_rest.is_valid() and _rest.call()):
		return
	drawn = PackedStringArray()
	var n := 0
	while _at < _pics.size() and n < PER_FRAME:
		var tex := _pics[_at]
		_at += 1
		n += 1
		if drawn.size() < 3:
			drawn.append(tex.resource_path.get_file() if tex != null and tex.resource_path != "" else "tex%d" % _at)
		if _mark:
			WarmMarks.add(tex)
		if tex != null:
			draw_texture_rect(tex, Rect2(GRID_FROM + Vector2(_at % GRID_COLS, (_at / GRID_COLS) % GRID_COLS) * GRID_STEP, Vector2(4, 4)), false)
	if _at >= _pics.size():
		while _form_at < _forms.size() and n < FORMS_PER_FRAME:  # 변형·짝패 제 그림: 실제 패 그림과 같은 다각형 길
			var u := _forms[_form_at]
			_form_at += 1
			n += 1
			if drawn.size() < 3:
				drawn.append(String(u.id))
			FormPairArt.draw(self, _build, u, CARD, 0.012)
			if _mark:
				WarmMarks.add(u)
