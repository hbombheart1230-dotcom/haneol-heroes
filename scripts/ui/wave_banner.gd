class_name WaveBanner
extends RefCounted
## 물결 시작 알림의 상태와 그리기 ("첫째 물결"): 무대 시작 문구와 같은 결 (옻칠 띠 + 금선 + 붓글씨 제목).
## 입력을 막지 않고 판을 멈추지 않는다. 막혀 있는 동안(무대 시작 문구·조작 안내)에는 기다렸다 그 뒤에 뜬다.

var _title: String = ""
var _note: String = ""
var _pending: bool = false
var _clear := false  ## 떠 있는(기다리는) 글이 물결 끝 글인가
var _age: float = -1.0  ## 보이는 중이면 0~show_time, 아니면 -1


## 판 시작 예열(FxWarmupLayer)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: 모든 물결 제목(한 줄로)과 중간 우두머리 줄.
static func warm_texts() -> Array:
	var d := WaveBannerData.default()
	var titles := PackedStringArray()
	for i in d.ordinals.size():
		titles.append(d.title_for(i))
	titles.append(d.clear_format % "")  # 물결 끝 글 ("끝")
	return [[UiStyle.TITLE_FONT, " ".join(titles), d.title_size, 6], [UiStyle.BODY_FONT, d.elite_note, d.note_size, 4]]


## 알림 요청. elite면 중간 우두머리 줄을 붙인다. w가 제 글을 가졌으면 그 글로 (적장 사냥의 칸).
func request(index: int, elite: bool, w: WaveData = null) -> void:
	var d := WaveBannerData.default()
	_title = d.title_for(index)
	_note = d.elite_note if elite else ""
	if w and w.title != "":
		_title = w.title
		_note = w.note
	_clear = false
	_pending = true


## 물결을 다 깼다 ("첫째 물결 끝"): 바로 띄운다 (패가 그 뒤에 뜨고, 패가 닫히면 남은 시간만큼 더 보인다).
func request_clear(index: int, w: WaveData = null) -> void:
	var d := WaveBannerData.default()
	_title = Loc.t(d.clear_format) % Loc.t(w.title if w and w.title != "" else d.title_for(index))  # 영어: 틀과 제목을 따로 옮긴 뒤 조립
	_note = ""
	_pending = false
	_age = 0.0
	_clear = true


## 떠 있는 것이 물결 끝 글이면 거둔다.
func drop_clear() -> void:
	if _clear and _age >= 0.0:
		_age = -1.0


## blocked = 다른 문구가 떠 있거나 조작 안내 중. cancel = 안내 중이라 대기 중인 알림을 버린다.
func tick(delta: float, blocked: bool, cancel: bool = false) -> void:
	if cancel:
		_pending = false
		_age = -1.0
		return
	if _pending and not blocked:
		_pending = false
		_age = 0.0
	elif _age >= 0.0:
		_age += delta
		if _age >= WaveBannerData.default().show_time:
			_age = -1.0


func is_showing() -> bool:
	return _age >= 0.0


func is_pending() -> bool:
	return _pending


func title() -> String:
	return _title


## 지금 알파 (0이면 안 보임).
func alpha() -> float:
	if _age < 0.0:
		return 0.0
	var d := WaveBannerData.default()
	return minf(clampf(_age / maxf(d.fade_in, 0.01), 0.0, 1.0), clampf((d.show_time - _age) / maxf(d.fade_out, 0.01), 0.0, 1.0))


func draw(c: CanvasItem, size: Vector2) -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var d := WaveBannerData.default()
	var bv := BossClearView.band(c, d.y_ratio)  # 우두머리 싸움: 체력 막대 아래로·옅게
	var y := size.y * bv.x
	var band := Rect2(0, y - d.band_height * 0.5, size.x, d.band_height)
	c.draw_rect(band, Color(UiStyle.LACQUER, 0.8 * a * bv.y))
	c.draw_line(band.position, Vector2(band.end.x, band.position.y), Color(UiStyle.GOLD, a), 2.0)
	c.draw_line(Vector2(0, band.end.y), band.end, Color(UiStyle.GOLD, a), 2.0)
	var ty := y + d.title_size * 0.3 - (14.0 if _note != "" else 0.0)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(0, ty), _title, d.title_size, Color(UiStyle.GOLD, a), size.x)
	if _note != "":
		UiStyle.gold_rule(c, Vector2(size.x * 0.5, ty + 18), size.x * 0.16, a)
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, ty + 52), _note, d.note_size, Color(UiStyle.PAPER, 0.92 * a), size.x,
			Color(0, 0, 0, 0.6 * a), 4)
