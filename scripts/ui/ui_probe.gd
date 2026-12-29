class_name UiProbe
extends RefCounted
## 화면 글·판 자리 적기 (시험·촬영용): 켜 두면 UiStyle을 지난 글과 판·단추가 어디에 얼마나 크게 그려졌는지 log에 쌓인다.
## 평소(on = false)에는 아무것도 안 한다. 재는 규칙은 tools/ui/menu_check.gd, 화면 만들기는 tools/ui/menu_scenes.gd.

static var on := false
## 글 {kind: "text", owner, text, px, rect(글자가 차지한 자리), width(받은 칸 폭, -1 = 없음), clip(칸보다 길어 잘림), alpha, ink(글자 색)},
## 판 {kind: "panel"|"button", owner, rect}.
static var log: Array[Dictionary] = []


static func start() -> void:
	log = []
	on = true


static func stop() -> Array[Dictionary]:
	on = false
	var out := log
	log = []
	return out


## 글 한 줄 (이미 화면 언어로 옮긴 글). 가운데 맞춤은 width ≥ 0, 왼쪽 맞춤은 -1 (UiStyle.text와 같은 뜻).
static func text(c: CanvasItem, font: Font, pos: Vector2, s: String, px: int, width: float, alpha: float = 1.0,
		ink: Color = Color.WHITE) -> void:
	if s.strip_edges() == "" or alpha <= 0.05:
		return
	var got := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := pos.x if width < 0.0 else pos.x + (width - got) * 0.5
	log.append({"kind": "text", "owner": c, "text": s, "px": px, "rect": Rect2(x, pos.y - px * 0.78, got, px * 0.95),
		"base": pos.y, "width": width, "clip": width >= 0.0 and got > width + 0.5, "alpha": alpha, "ink": ink})


## 줄 나누기에서 뒤가 버려진 글.
static func cut(s: String) -> void:
	log.append({"kind": "cut", "owner": null, "text": s, "rect": Rect2()})


## 이 화면을 어둡게 덮었다: 그 밑에 그린 것은 재지 않는다 (확인 상자 뒤의 줄들).
static func veil(c: CanvasItem) -> void:
	log = log.filter(func(e: Dictionary) -> bool: return e["owner"] != c)


static func box(c: CanvasItem, r: Rect2, kind: String = "panel") -> void:
	log.append({"kind": kind, "owner": c, "rect": r})
