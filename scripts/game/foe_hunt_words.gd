class_name FoeHuntWords
extends Control
## 적장 사냥의 붓글씨 (사용자 12-26 이어 싸우기): 다음 적장 이름은 작게 약 1초, 난이도가 바뀔 때만 '어려움'·'지옥'을 크게 한 번.
## 아무것도 멈추지 않고 화면을 덮지도 않는다. 패를 고르는 동안은 숨는다. 수치는 FoeHuntData.

const NODE := "FoeHuntWords"

var _name := ""
var _level := ""
var _name_t := INF
var _level_t := INF
var _ink := UiStyle.PAPER
var _drawn := false


static func attach(m: Node) -> FoeHuntWords:
	var layer := m.get_node_or_null("HUD")
	if layer == null:
		return null
	var w := FoeHuntWords.new()
	w.name = NODE
	layer.add_child(w)
	UiStyle.fill(w)
	return w


func _ready() -> void:
	add_to_group(SealChoice.BATTLE_TEXT)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func names(list: PackedStringArray) -> void:
	_name = " · ".join(list)
	_name_t = 0.0


func level(value: int) -> void:
	for e in DifficultyList.get_default().entries:
		if e and e.level == value:
			_level = Loc.t(e.title)
			_ink = e.seal_ink.lightened(0.2) if value > 0 else UiStyle.GOLD
			_level_t = 0.0


## 순수: 뜨고 지는 진하기 (0.15초에 뜨고 끝 0.25초에 진다).
static func alpha(t: float, secs: float) -> float:
	return minf(clampf(t / 0.15, 0.0, 1.0), clampf((secs - t) / 0.25, 0.0, 1.0))


func _process(delta: float) -> void:
	_name_t += delta
	_level_t += delta
	var d := FoeHunt.data()
	var on := _name_t < d.name_time or _level_t < d.level_time
	if on or _drawn:
		queue_redraw()


func _draw() -> void:
	var d := FoeHunt.data()
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	_drawn = false
	var a := alpha(_name_t, d.name_time)
	if a > 0.0:
		_drawn = true
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, vp.y * d.words_y.x), _name, BossBanner.fit_px(_name, d.words_px.x, vp.x * 0.9),
			Color(UiStyle.PAPER, a), vp.x, Color(0, 0, 0, 0.8), 6)
	a = alpha(_level_t, d.level_time)
	if a > 0.0:
		_drawn = true
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, vp.y * d.words_y.y), _level, d.words_px.y, Color(_ink, a), vp.x, Color(0, 0, 0, 0.9), 10)
