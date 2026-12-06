class_name SynergyBanner
extends Control
## 강화 패 짝이 맞은 순간 위쪽 띠: "짝이 맞았다 · 젖은 바다" (SynergyState.announce에서 하나씩).
## 패 고르기 화면이 닫히고 판이 다시 돌 때 show_time초, 끝 fade_time초 동안 흐려진다. 둘 이상이면 차례로.
## 입력을 막지 않는다. 글은 영웅 대사 줄과 같은 붓글씨 (UiStyle.TITLE_FONT), 색은 금 (붉은 인주 안 씀).

@export var show_time: float = 1.2
@export var fade_time: float = 0.3
@export var font_px: int = 40
## 띠 세로 자리 (화면 높이 비율)와 높이 (px).
@export var y_ratio: float = 0.2
@export var band_height: float = 76.0

var current: SynergyDef
var _left := 0.0


## HUD에 붙인다.
static func attach(hud: Control) -> SynergyBanner:
	var b := SynergyBanner.new()
	hud.add_child(b)
	return b


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 트리 안에서 앵커만 바꾸면 크기가 0으로 남는다
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
	elif not SynergyState.announce.is_empty():
		current = SynergyState.announce.pop_front()
		_left = show_time
	queue_redraw()


## 0~1 진하기.
func alpha() -> float:
	if _left <= 0.0 or current == null:
		return 0.0
	return clampf(_left / maxf(fade_time, 0.001), 0.0, 1.0)


func text_of(syn: SynergyDef) -> String:
	return Loc.t("짝이 맞았다 · ") + Loc.t(syn.title)


func _draw() -> void:
	var a := alpha()
	if a <= 0.0:
		return
	var y := size.y * y_ratio
	draw_rect(Rect2(0, y - band_height * 0.5, size.x, band_height), Color(UiStyle.LACQUER, 0.85 * a))
	draw_line(Vector2(0, y - band_height * 0.5), Vector2(size.x, y - band_height * 0.5), Color(UiStyle.GOLD, a), 2.0)
	draw_line(Vector2(0, y + band_height * 0.5), Vector2(size.x, y + band_height * 0.5), Color(UiStyle.GOLD, a), 2.0)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, y + font_px * 0.36), text_of(current), font_px,
		Color(UiStyle.GOLD, a), size.x, Color(0, 0, 0, 0.9 * a), 6)
