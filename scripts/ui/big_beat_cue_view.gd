class_name BigBeatCueView
extends Node2D
## 필살 앞 무력화 체크 연출 (BossBreakCheck, 보스 틀 — 사용자 12-09 "필살이 어떤거야? 티도 안 나드라"): 체크 동안 화면 가장자리 먹 번짐,
## 우두머리 외침을 큰 붓글씨로, 위쪽 띠에 큰 무력화 막대(남은 게이지, 쪽빛) + 남은 초 3·2·1, 카메라가 우두머리 쪽으로 당김.
## 깨면 '기세를 꺾었다!' 크게 + 더 당김, 못 깨면 화면 크게 흔들림. 붓 그림·글자만, 빨강 없음 (예고 전용).
## 시뮬(GameTime.clock)에서는 만들지 않는다.

const EDGE_INK := Color(0.03, 0.03, 0.05, 0.62)
const LINE_PX := 58
const MAX_STEP := 0.05
const DONE_PX := 64
const FIT := 0.94  # 띠 글이 차지할 수 있는 화면 너비 몫
const BAR_W := 0.8
const BAR_H := 36.0
const BAR_Y := 0.17  # 위쪽 띠 (우두머리 체력 막대 아래, 메인 12-13 '크게')
const PUSH := 1.1
const PUSH_OK := 1.2
## 우두머리에 거는 지금 연출 (BossBreakCheck가 성공·실패·접기 때 찾는다). 연출이 사라지면 지운다.
const META := &"big_beat_cue_view"
const GROUP := &"big_beat_cue"

var boss: Enemy
## 당긴 카메라와 그 줌 트윈: 끝날 때 아직 우리 트윈이면 되돌린다 (그사이 마무리 줌 등이 가져갔으면 손대지 않음).
var cam: Camera2D
var _tw: Tween
var label := ""
var total := 3.0
var _t := 0.0
var _done := 0.0  # 깬 뒤 남은 글 시간
var _cam_left := false
## 외침만 (셈 없는 틀, 와키 '아주 빠름' check_time 0): 막대·남은 초 없이 total초 뒤 걷힌다 (12-14: 와키 필살 이름이 화면에 안 떴음).
var shout_only := false
## 외침만 보이는 초.
const SHOUT_TIME := 1.3
## 셈 밖 휘청 글 (12-15 연구): 금빛 '기세를 꺾었다!' 자리에 한지빛 작은 글만 (가장자리 먹·당김 없음). 비면 보통 연출.
var stagger_word := ""
static var _word: WeakRef  # 마지막 띠 글
var stagger_y := 0.62  # 화면 높이 비율 (12-17: 필살 셈·안내는 위 띠 0.2 — 영웅을 가리지 않게)
## 필살 범위 밖으로 피함 (12-17 사용자 '내닫기로 뛰쳐나가면 살려는 드릴게'): 작은 먹빛 '피했다' — 금빛은 기꺾 전용.
var done_dodge := false
var dodge_tip := ""  # 그 아래 잠깐 뒤따르는 한마디 (시마즈: 기꺾은 반격)
const TIP_PX := 46
const TIP_AT := 0.35  # "피했다"를 먼저 읽고
const TIP_SECS := 1.7
var stagger_px := 44
var _fit := ["", 0.0, 0, 0, 0.0]  # 띠 글을 화면 너비에 맞춘 크기 [글, 너비, 청한 px, 맞춘 px, 그 글 너비]
var _run: Object  # 글이 뜰 때 걸려 있던 디버프 (그 할 일 글이면 풀릴 때 함께 걷힌다)
## 머리 글 (PilsalTell '꺾어라!', 금빛 = 기꺾으로 이어지는 것): head_left초 동안 혼자 크게, 그 뒤 그 자리에 본문만 (거인 몸을 세 줄이 덮던 것, 12-24).
var gold_first := false
var head := ""
var head_left := 0.0
var head_px := 84


static func show_for(b: Enemy, seconds: float, text: String) -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree():
		return
	var v := _make(b, seconds, text)  # 남은 옛 연출을 걷은 뒤 흐림
	_fx_dim(true)
	BossPilsalSky.rise(b)  # 필살 하늘·큰 북 (12-16)
	v._tw = push(PUSH, 0.35, maxf(seconds - 0.35, 0.0), 0.0, v.cam)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_jing", 0.0)
		fb.play(&"riser", 0.0)  # 바람 오르는 소리 (소리 묶음 '새로'만 — 지금 묶음엔 없어서 조용)


## 셈 없는 필살 (check_time 0): 외침 글만 SHOUT_TIME초 (흐림·당김 없음, 징 소리만).
static func shout(b: Enemy, text: String) -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree() or text == "":
		return
	var v := _make(b, SHOUT_TIME, text)
	v.shout_only = true
	BossPilsalSky.rise(b)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_jing", 0.0)


## 필살 마지막 칼을 피했다 (BossPilsalDodge, 셈 막대 없음): 금빛 '기세를 꺾었다!'만 (성공 때만 보임).
static func dodge_success(b: Enemy) -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree():
		return
	_make(b, 0.0, "")
	succeed(b)


## 필살 범위 밖으로 피함 (PilsalRange, 12-17): 작은 먹빛 '피했다' — 당김·큰 북 없이, 그로기 아님.
static func dodged(b: Enemy, tip: String = "") -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree():
		return
	var v := _make(b, 0.0, "")
	v.done_dodge = true
	_word = weakref(v)
	v.dodge_tip = tip
	v._done = TIP_SECS if tip != "" else 0.9
	v.stagger_y = AnswerSide.pick(b, AnswerSide.TOP, dodge_plate(tip, b.get_viewport_rect().size.x), v._done)  # 다른 답 글과 같은 자리 규칙 (12-29)
	v._cam_left = true
	_fx_dim(false)
	# 소리는 부르는 쪽(PilsalResult.dodged)이 낸다: BigMoment "pilsal_dodge"의 낮은 북 (기꺾의 큰 북과 구별)


## '피했다'와 그 아래 한마디가 차지하는 자리 (AnswerSide.plate_of와 같은 기준: 첫 줄 밑줄이 0).
static func dodge_plate(tip: String, width: float) -> Rect2:
	var r := AnswerSide.plate_of(Loc.t("피했다"), int(DONE_PX * 0.95))
	if tip == "":
		return r
	var shown := Loc.t(tip)
	var sub := AnswerSide.plate_of(shown, fit_line(shown, TIP_PX, width * 0.8))
	sub.position.y += TIP_PX * 1.35
	return r.merge(sub)


## 셈 밖에서 깼다 (휘청, 그로기 아님): 금빛 자리에 한지빛 작은 글 secs초 — 금빛은 그로기 성공 전용으로 남긴다 (12-15 연구).
static func stagger(b: Enemy, text: String, secs: float, px: int, y: float = 0.62, head_word: String = "", head_secs: float = 0.0, head_size: int = 84) -> void:
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree() or (text == "" and (head_word == "" or head_secs <= 0.0)):
		return
	var v := _make(b, 0.0, "")
	v.stagger_word = text
	_word = weakref(v)
	v._run = BossDebuff.of(b)
	v.stagger_px = px
	var plate := AnswerSide.plate_of(Loc.t(text), px)
	plate = plate.merge(AnswerSide.plate_of(Loc.t(head_word), head_size)) if head_word != "" else plate
	v.stagger_y = AnswerSide.pick(b, y, plate, secs)  # 대장이 위 띠 자리에 있으면 빈 쪽으로 (12-29)
	v.gold_first = head_word != ""
	v.head = head_word
	v.head_left = head_secs if head_word != "" else 0.0
	v.head_px = head_size
	v._done = secs
	v._cam_left = true  # 당김 없음


## 이 글(text)이 아직 떠 있으면 secs초 안에 걷는다: 이미 풀었는데 "화살표로!"가 남아 있었다 (12-28).
static func fold(b: Enemy, text: String, secs: float) -> void:
	var v := of(b)
	if v and text != "" and v.stagger_word == text:
		v._done = minf(v._done, secs)


## 풀어낸 순간: 떠 있던 안내(text) 자리에 to를 갈아 끼운다. 그 사이 다른 글(필살 외침·기세)이 떠 있으면 건드리지 않는다.
static func answer(b: Enemy, text: String, to: String, secs: float, px: int, y: float) -> void:
	var v := of(b)
	if v == null or v.stagger_word == text:
		stagger(b, to, secs, px, y)


## 연출 층을 만들어 우두머리에 건다 (남은 옛 연출은 먼저 걷는다).
static func _make(b: Enemy, seconds: float, text: String) -> BigBeatCueView:
	dismiss(b)
	var layer := CanvasLayer.new()
	layer.layer = 4
	var v := BigBeatCueView.new()
	v.boss = b
	v.label = text
	v.total = seconds
	v.add_to_group(GROUP)
	layer.add_child(v)
	var host: Node = b.get_tree().current_scene if b.get_tree().current_scene else b.get_tree().root
	host.add_child(layer)
	b.set_meta(META, v)
	var fb := Feedback.instance
	v.cam = fb.camera if fb else null
	return v


## 체크 성공 (BossBreakCheck.on_break): 필살 취소.
static func succeed(b: Enemy) -> void:
	if GameTime.clock.is_valid():  # 시뮬
		return
	var v := of(b)
	var tw := push(PUSH_OK, 0.1, 1.0, 0.45)
	_fx_dim(false)  # 흐림은 기 모으기 동안만: 깨는 순간 바로 걷는다 (그로기에 몰아치는 타격이 흐리지 않게, 검토 12-10)
	if v:
		v._done = 1.4
		v._tw = tw
		v._cam_left = true  # 성공 당김이 스스로 돌아온다
	var fb := Feedback.instance
	if fb:
		if not BigMoment.fire(&"pilsal_ok"):
			fb.play(&"gugak_big", 0.0)
		fb.add_trauma(fb.feel.poise_trauma * 1.5)
		HapticPlayer.request(fb, fb.feel.haptic_impact_ms * 2, 1.0, true)


## 체크 실패: 필살이 그대로 나간다 — 화면 크게 흔들림·북.
static func fail(b: Enemy) -> void:
	if GameTime.clock.is_valid():  # 시뮬
		return
	var v := of(b)
	if v:
		v._cam_left = true
		v._close()
	push(1.0, 0.25, 0.0, 0.0)
	var fb := Feedback.instance
	if fb:
		if not BigMoment.fire(&"pilsal_fail"):
			fb.play(&"gugak_buk", 0.0)
		fb.add_trauma(fb.feel.poise_trauma * 2.0)


## 체크가 접혔다 (BossBreakCheck.cancel — 단계 넘김·광폭 외침): 실패 북·흔들림 없이 조용히 걷는다.
## 필살 답 글이 떠 있나 (처음 안내 띠 FirstTimeTip이 겹치지 않게 비켜 준다, 메인 12-24).
static func word_up() -> bool:
	var v := _word.get_ref() as BigBeatCueView if _word else null
	return v != null and v.is_inside_tree() and (v.stagger_word != "" or v.head_left > 0.0 or v.done_dodge) and v._done > 0.0


## 결과 화면으로 멈출 때 (Main._freeze_result): 떠 있던 필살 답 안내·외침·군기 글(BossFlagPrompt)을 모두 걷는다 (제 시간이 남은 만큼 결과 판 위에 겹쳤다, 12-28).
static func clear_all(tree: SceneTree) -> void:
	if tree:
		for v in tree.get_nodes_in_group(GROUP):
			if v is BigBeatCueView:
				(v as BigBeatCueView)._close()
			else:
				v.get_parent().queue_free()


static func dismiss(b: Enemy) -> void:
	var v := of(b)
	if v:
		v._close()


## 우두머리 b에 걸린 연출 (없거나 이미 사라졌으면 null — 사라진 것은 메타도 지움). 꺼내기 전에 살아 있는지 본다.
static func of(b: Enemy) -> BigBeatCueView:
	if b == null or not is_instance_valid(b) or not b.has_meta(META):
		return null
	var o: Variant = b.get_meta(META)
	if not is_instance_valid(o):
		b.remove_meta(META)
		return null
	return o as BigBeatCueView


## 카메라 줌을 기준(base_zoom 메타) × mult로 t_in초에, hold초 머문 뒤 back초에 기준으로 (실제 시간). back 0이면 머문 채.
## cam이 비면 Feedback 카메라. 건 트윈을 돌려준다 (카메라가 없으면 null).
static func push(mult: float, t_in: float, hold: float, back: float, cam: Camera2D = null) -> Tween:
	if cam == null or not is_instance_valid(cam):
		var fb := Feedback.instance
		cam = fb.camera if fb else null
	if cam == null:
		return null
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
	return tw


## 연출을 걷는다: 카메라가 아직 우리 당김이면 되돌리고, 우두머리 메타를 지우고, 층째 지운다.
func _close() -> void:
	_fx_dim(false)
	if not _cam_left:
		_cam_left = true
		if cam and is_instance_valid(cam) and _tw and cam.has_meta(&"zoom_tween") and cam.get_meta(&"zoom_tween") == _tw:  # 마무리 줌 등이 가져갔으면 그대로
			_tw = push(1.0, 0.2, 0.0, 0.0, cam)
	if is_instance_valid(boss) and of(boss) == self:
		boss.remove_meta(META)
	if get_parent():
		get_parent().queue_free()
	else:
		queue_free()


func _exit_tree() -> void:
	_fx_dim(false)
	if is_instance_valid(boss) and of(boss) == self:
		boss.remove_meta(META)


## 기 모으기 동안만 영웅 타격 불똥·숫자(FxLayer)를 흐리게 (메인 12-09 "기 모으기 동안만, 싸움 내내는 아님") — 경고가 한 가지 강한 정보로.
const FX_DIM := 0.22  # 메인 12-10 "기 모으기 동안만 더 흐리게"
static func _fx_dim(on: bool) -> void:
	var fb := Feedback.instance
	if fb == null:
		return
	for n in [fb.fx, fb.get("skill_vfx"), fb.get("decals")]:  # 타격 불똥·숫자 + 기술 그림 (흰 잔상까지, Codex 12-10)
		var ci := n as CanvasItem
		if ci and is_instance_valid(ci):
			ci.modulate.a = FX_DIM if on else 1.0


## 순수: 이 틀의 진짜 초. 타격 멈춤이 막 시작된 틀은 delta가 아직 멈추기 전 값이라, 배율로 나누면 글이 한 번에 0.3초 넘게 줄었다 (12-23 영상) → 멈춤 중엔 한 틀 상한.
static func real_step(delta: float, time_scale: float) -> float:
	if delta <= 0.0:  # 세상이 완전히 멈춤 (배율 0): 그래도 글은 흘러 사라진다
		return 1.0 / 60.0
	return delta if time_scale >= 1.0 else minf(delta / maxf(time_scale, 0.001), MAX_STEP)


func _process(delta: float) -> void:
	var real := real_step(delta, Engine.time_scale)
	_t += real
	head_left = maxf(head_left - real, 0.0)
	if _run and _done > 0.25 and is_instance_valid(boss) and BossDebuff.of(boss) != _run:
		var d := _run.get(&"d") as BossDebuffData  # 글이 먼저 뜨고 자료는 바로 뒤에 담긴다: 풀린 지금 읽는다
		if d and d.word == stagger_word:
			_done = 0.25  # 벗어났다: 할 일 글이 남지 않게
		_run = null
	if _done > 0.0:
		_done -= real
		if _done <= 0.0 or (stagger_word == "" and head != "" and head_left <= 0.0):
			_close()
	elif shout_only:
		if _t >= total or not is_instance_valid(boss) or boss.health == null or boss.health.is_dead():
			_close()
	elif not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() or not BossBreakCheck.checking(boss):
		_close()  # 체크 끝·우두머리 죽음: 덮개·당김을 곧바로
	queue_redraw()


## 띠 글 뒤 먹 번짐 (InkPlate): 글 크기 px, 줄 수, 글 너비 wide.
func _plate(vp: Vector2, px: int, rows: int, a: float, wide: float) -> void:
	InkPlate.paint(self, InkPlate.around(vp.x * 0.5, vp.y * stagger_y, px, rows, wide), Color(InkPlate.INK, InkPlate.INK.a * a))


## 띠 글이 width 너비 화면에 다 들어가는 크기: 가장 긴 줄에 맞춘다 (영어만 줄고 한국어는 그대로, UiStyle.fit_px).
static func fit_line(shown: String, px: int, width: float) -> int:
	for line in shown.split("\n"):
		px = UiStyle.fit_px(UiStyle.TITLE_FONT, line, px, width * FIT)
	return px


func _fitted(width: float) -> int:
	if _fit[0] != stagger_word or _fit[1] != width or _fit[2] != stagger_px:
		var px := fit_line(Loc.t(stagger_word), stagger_px, width)
		_fit = [stagger_word, width, stagger_px, px, InkPlate.wide_of(Loc.t(stagger_word), px)]
	return _fit[3]


func _draw() -> void:
	var vp := get_viewport_rect().size
	if stagger_word != "" or head != "":
		var sa := clampf(_done / 0.3, 0.0, 1.0)
		var heading := head_left > 0.0
		if heading:  # 머리 글만 크게 (금빛)
			_plate(vp, head_px, 1, sa, InkPlate.wide_of(Loc.t(head), head_px))
			UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, vp.y * stagger_y), Loc.t(head), head_px, Color(UiStyle.GOLD, sa), vp.x, Color(UiStyle.INK, sa), 12)
			return
		if stagger_word == "":
			return
		var lines := Loc.t(stagger_word).split("\n")  # 긴 안내는 두 줄로 (글을 줄이지 않고 크게, 12-23)
		var px := _fitted(vp.x)
		_plate(vp, px, lines.size(), sa, _fit[4])
		for i in lines.size():
			UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, vp.y * stagger_y + px * 1.15 * i), lines[i], px, Color(UiStyle.PAPER, sa), vp.x, Color(UiStyle.INK, sa), 12)
		return
	var k := clampf(_t / 0.25, 0.0, 1.0)
	var ink := Color(EDGE_INK, EDGE_INK.a * k)
	InkVeil.frame(self, Rect2(Vector2.ZERO, vp), ink)  # 안쪽으로 차츰 옅게 (12-28: 번짐 그림 넷은 안쪽 끝이 곧은 줄이었다)
	var font := UiStyle.TITLE_FONT
	if _done > 0.0:
		var a := clampf(_done / 0.4, 0.0, 1.0)
		if done_dodge:  # 먹빛 글 + 짙은 한지빛 판 (금빛은 기꺾 전용). 12-17 검토: 작고 흐림 → 크게·진하게, 위 띠 (영웅 안 가림)
			var px := int(DONE_PX * 0.95)
			var tip := clampf((_t - TIP_AT) / 0.12, 0.0, 1.0) if dodge_tip != "" else 0.0
			var shown := Loc.t(dodge_tip)
			var tip_px := fit_line(shown, TIP_PX, vp.x * 0.8)
			var pr := InkPlate.around(vp.x * 0.5, vp.y * stagger_y, px, 1, maxf(InkPlate.wide_of(Loc.t("피했다"), px), InkPlate.wide_of(shown, tip_px)))
			InkPlate.paint(self, pr.grow_side(SIDE_BOTTOM, TIP_PX * 1.2 * tip), Color(UiStyle.PAPER, 0.95 * a))
			if tip > 0.0:
				UiStyle.text(self, font, Vector2(0, vp.y * stagger_y + TIP_PX * 1.35), shown, tip_px, Color(UiStyle.INK, a * tip), vp.x, Color(UiStyle.PAPER, a * tip), 10)
			UiStyle.text(self, font, Vector2(0, vp.y * stagger_y), Loc.t("피했다"), px, Color(UiStyle.INK, a), vp.x, Color(UiStyle.PAPER, a), 10)
			return
		InkVeil.band(self, Rect2(0.0, vp.y * 0.62 - DONE_PX * 1.85, vp.x, DONE_PX * 3.0), Color(0.02, 0.02, 0.04, 0.75 * a))  # 글 뒤 번짐 (Codex 12-10 "타격 연출에 묻힘")
		UiStyle.text(self, font, Vector2(0, vp.y * 0.62), Loc.t("기세를 꺾었다!"), DONE_PX, Color(UiStyle.GOLD, a), vp.x, Color(UiStyle.INK, 0.95 * a), 10)
		return
	var s := 1.25 - 0.25 * k
	InkVeil.band(self, Rect2(0.0, vp.y * 0.6 - LINE_PX * 1.9, vp.x, LINE_PX * 3.0 + 84 * 1.2), Color(0.02, 0.02, 0.04, 0.65 * k))  # 외침·셈 뒤 먹 번짐 (깃발 알림과 같은 값, 밝은 낮 바탕에서도 읽히게 12-14)
	draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.6), 0.0, Vector2(s, s))  # 글자는 한 크기로 그려 늘린다: 틀마다 크기를 바꾸면 틀마다 글자판을 새로 만든다 (12-23)
	UiStyle.text(self, font, Vector2(-vp.x * 0.5, 0), Loc.t(label), LINE_PX, Color(UiStyle.PAPER, k), vp.x, Color(UiStyle.INK, 0.95 * k), 10)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if shout_only or not is_instance_valid(boss) or boss.poise == null:
		return
	# 무력화 막대 A (메인 12-13): 위쪽 띠에 큰 막대 — 남은 게이지가 맞을 때마다 줄고, 0이 되면 필살 취소 + 그로기.
	# 쪽빛 (금빛은 무력화 성공 '기세를 꺾었다!'만, 빨강은 적 예고만). 깎인 자리는 작은 막대와 같은 한지빛 획 (BossBreakBar.paint).
	var r := Rect2(vp.x * (1.0 - BAR_W) * 0.5, vp.y * BAR_Y, vp.x * BAR_W, BAR_H)
	BossBreakBar.paint(self, r, boss, maxf(BossBreak.ratio(boss), 0.0), 7.0, 0.9 * k)
	var left := maxf(float(boss.get_meta(BossBreakCheck.UNTIL, 0.0)) - EnemyAttack.now_sec(), 0.0)
	var cpx := 84 if left < 1.0 else 56  # 남은 초 크게, 마지막 1초는 더 크게 경고 (Codex 12-10, 빨강 없이, 크기 두 개만 — 글자 그림 캐시)
	UiStyle.text(self, font, Vector2(0, vp.y * 0.6 + LINE_PX * 0.5 + cpx * 0.6), str(ceili(left)), cpx, Color(UiStyle.PAPER, k), vp.x, Color(UiStyle.INK, 0.9 * k), 8)  # 외침 글 아래 (막대 아래는 우두머리와 겹침)
