class_name BigBeatCueView
extends Node2D
## 필살 앞 무력화 체크 연출 (BossBreakCheck, 보스 틀 — 사용자 12-09 "필살이 어떤거야? 티도 안 나드라"): 체크 동안 화면 가장자리 먹 번짐,
## 우두머리 외침을 큰 붓글씨로, 금빛 체크 막대(채운 게이지) + 남은 초 3·2·1, 카메라가 우두머리 쪽으로 당김.
## 깨면 '기세를 꺾었다!' 크게 + 더 당김, 못 깨면 화면 크게 흔들림. 붓 그림·글자만, 빨강 없음 (예고 전용).
## 시뮬(GameTime.clock)에서는 만들지 않는다.

const EDGE_INK := Color(0.03, 0.03, 0.05, 0.62)
const LINE_PX := 58
const DONE_PX := 64
const BAR_W := 0.62
const BAR_H := 26.0
const PUSH := 1.1
const PUSH_OK := 1.2

var boss: Enemy
var label := ""
var total := 3.0
var _t := 0.0
var _done := 0.0  # 깬 뒤 남은 글 시간
var _cam_left := false


static func show_for(b: Enemy, seconds: float, text: String) -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	var v := BigBeatCueView.new()
	v.boss = b
	v.label = text
	v.total = seconds
	layer.add_child(v)
	var host: Node = b.get_tree().current_scene if b.get_tree().current_scene else b.get_tree().root
	host.add_child(layer)
	b.set_meta(&"big_beat_cue_view", v)
	push(PUSH, 0.35, maxf(seconds - 0.35, 0.0), 0.0)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_jing", 0.0)


## 체크 성공 (BossBreakCheck.on_break): 필살 취소.
static func succeed(b: Enemy) -> void:
	if GameTime.clock.is_valid():  # 시뮬
		return
	var v := b.get_meta(&"big_beat_cue_view") as BigBeatCueView if b and b.has_meta(&"big_beat_cue_view") else null
	if v and is_instance_valid(v):
		v._done = 1.4
	push(PUSH_OK, 0.1, 1.0, 0.45)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_big", 0.0)
		fb.add_trauma(fb.feel.poise_trauma * 1.5)
		fb.haptic(fb.feel.haptic_impact_ms * 2, 1.0)


## 체크 실패: 필살이 그대로 나간다 — 화면 크게 흔들림·북.
static func fail(b: Enemy) -> void:
	if GameTime.clock.is_valid():  # 시뮬
		return
	var v := b.get_meta(&"big_beat_cue_view") as BigBeatCueView if b and b.has_meta(&"big_beat_cue_view") else null
	if v and is_instance_valid(v):
		v.get_parent().queue_free()
	push(1.0, 0.25, 0.0, 0.0)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_buk", 0.0)
		fb.add_trauma(fb.feel.poise_trauma * 2.0)


## 카메라 줌을 기준(base_zoom 메타) × mult로 t_in초에, hold초 머문 뒤 back초에 기준으로 (실제 시간). back 0이면 머문 채.
static func push(mult: float, t_in: float, hold: float, back: float) -> void:
	var fb := Feedback.instance
	var cam := fb.camera if fb else null
	if cam == null:
		return
	var base: Vector2 = cam.get_meta(&"base_zoom", cam.zoom)
	cam.set_meta(&"base_zoom", base)
	var old: Tween = cam.get_meta(&"zoom_tween") if cam.has_meta(&"zoom_tween") else null
	if old and old.is_valid():
		old.kill()
	var tw := cam.create_tween().set_ignore_time_scale(true)
	tw.tween_property(cam, "zoom", base * mult, maxf(t_in, 0.01)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hold > 0.0:
		tw.tween_interval(hold)
	if back > 0.0:
		tw.tween_property(cam, "zoom", base, back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam.set_meta(&"zoom_tween", tw)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	_t += real
	if _done > 0.0:
		_done -= real
		if _done <= 0.0:
			get_parent().queue_free()
	elif not is_instance_valid(boss) or not BossBreakCheck.checking(boss):
		if not _cam_left:
			_cam_left = true
			push(1.0, 0.3, 0.0, 0.0)
		get_parent().queue_free()
	queue_redraw()


func _draw() -> void:
	var vp := get_viewport_rect().size
	var k := clampf(_t / 0.25, 0.0, 1.0)
	var ink := Color(EDGE_INK, EDGE_INK.a * k)
	var ew := vp.x * 0.16
	var eh := vp.y * 0.1
	InkPaint.wash_rect(self, Rect2(-ew * 0.4, -eh * 0.4, vp.x + ew * 0.8, eh * 1.4), ink)
	InkPaint.wash_rect(self, Rect2(-ew * 0.4, vp.y - eh, vp.x + ew * 0.8, eh * 1.4), ink)
	InkPaint.wash_rect(self, Rect2(-ew * 0.5, -eh, ew * 1.2, vp.y + eh * 2.0), ink)
	InkPaint.wash_rect(self, Rect2(vp.x - ew * 0.7, -eh, ew * 1.2, vp.y + eh * 2.0), ink)
	var font := UiStyle.TITLE_FONT
	if _done > 0.0:
		var a := clampf(_done / 0.4, 0.0, 1.0)
		UiStyle.text(self, font, Vector2(0, vp.y * 0.62), Loc.t("기세를 꺾었다!"), DONE_PX, Color(UiStyle.GOLD, a), vp.x, Color(UiStyle.INK, 0.95 * a), 10)
		return
	var s := 1.25 - 0.25 * k
	UiStyle.text(self, font, Vector2(0, vp.y * 0.6), Loc.t(label), int(LINE_PX * s), Color(UiStyle.PAPER, k), vp.x, Color(UiStyle.INK, 0.95 * k), 10)
	if not is_instance_valid(boss) or boss.poise == null:
		return
	var r := Rect2(vp.x * (1.0 - BAR_W) * 0.5, vp.y * 0.63, vp.x * BAR_W, BAR_H)  # 우두머리·영웅 아래 빈 곳 (머리 위는 겹침)
	InkPaint.bar(self, r, clampf(boss.poise.gauge / maxf(boss.poise.gauge_max, 0.01), 0.0, 1.0), UiStyle.GOLD, Color(1, 1, 1, 0.9 * k), 5.0)
	var left := maxf(float(boss.get_meta(BossBreakCheck.UNTIL, 0.0)) - EnemyAttack.now_sec(), 0.0)
	UiStyle.text(self, font, Vector2(0, r.end.y + 8.0), str(ceili(left)), 40, Color(UiStyle.GOLD, k), vp.x, Color(UiStyle.INK, 0.9 * k), 8)
