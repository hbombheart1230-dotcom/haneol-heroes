class_name Hud
extends Control
## P0 HUD: 체력, 남은 시간, 처치 수, 대시 충전, 결과 화면, 터치 디버그 표시.
## 고정 조이스틱 UI는 그리지 않는다. 디버그 표시는 show_touch_debug로 끌 수 있다.

@export var player: Player
@export var controller: TouchController
@export var show_touch_debug: bool = true
## 우두머리 체력 띠 오른쪽 여백(px): 오른쪽 위 톱니(설정) 단추 왼끝보다 안쪽에서 끝나게 (폴드 7 확인 — 예전 70은 톱니 밑으로 ~20px).
@export var boss_bar_right: float = 118.0  # 띠 밑칠 번짐(+22.5, BossBarDrawer.drawn_right)까지 톱니 왼끝 안쪽

var state: GameState
## P0-D 성능 기록. 결과 화면에 요약을 보여준다.
var perf: PerfStats
## 런 성장 진행 (경험치 막대·레벨 표시). 없으면 그리지 않는다.
var progress: RunProgress
## 구석 영웅 묶음 (초상·체력·경험치 고리·레벨 도장·적립 카드·레벨업 연출).
var badge := HeroBadge.new()
## 판 시작 때 띄우는 무대 이름 (연도 · 전장).
var stage: StageTheme
## 결과 화면에 띄울 영웅 열림 한 줄 ("한얼이 광개토를 불렀습니다", RunEnd.record가 넣는다). 비면 없음.
var unlock_line: String = ""
## 이 승리로 다음 전장이 새로 열렸나 (RunEnd.record).
var next_opened := false
## 진 판: 다시 하면 먼저 받는 패를 알리는 한 줄 (DefeatHint.lesson_line, RunEnd.record가 넣는다). 비면 없음.
var lesson_line: String = ""
## 쓰러지는 한 박자(DeathBeat) 동안 결과 판을 숨긴다 (판은 이미 끝났다).
var result_hold := false
## 이긴 판에서 기술 모습 단계가 올랐을 때 결과 화면 한 줄 (LookTier.rise_line)과 뜬 때(ms).
var look_line: String = ""
## 이긴 판 기록 (RunRecords.submit 결과 + stage·level, RunEnd가 넣는다). 비면 결과 화면 기록 띠 없음.
var run_record: Dictionary = {}
## 곁 모드 판의 결과 (SideMode.finish: mode·values·new·best·before). 비면 평소 판.
var side_result: Dictionary = {}
var look_at_ms: int = 0
## 같이 싸우기 단추 (쓰러짐 화면 안내가 읽는다, MainWiring이 붙인다).
var summon_button: HomeSummonButton
## 물결 진행 표시: 적 내보내는 쪽 (물결 모드일 때만 그린다).
var spawner: EnemySpawner
var _wave_prev_cleared: int = 0
var _wave_flash: float = 0.0
var _wave_clock: float = 0.0
var _wave_flash_at: int = -1
var _wave_banner := WaveBanner.new()
## 첫 전장 이름 띠 시간 (12-07: 3.2→2.6, 띠 동안은 적이 예고를 시작하지 않는다 — TellUnderUi.hold_attacks).
const STAGE_TITLE_TIME := 2.6
## 우두머리 체력 띠는 따로 그리는 층 (체력이 바뀔 때 Hud 전체를 다시 그리지 않게).
var boss_bar: BossBarView
var _bar_owner: Enemy


## Hud 그림을 다시 그리는 까닭별로 나눈 층 (HudLayer). 그리는 차례는 전과 같다: 영웅 묶음 → 내닫기·기술 단추 → 처치·시간 글 → 물결 줄·무대 이름·알림 띠 → 결과.
## 한 연출(경지 오름·물결 알림·무대 이름·반격 등)이 매 틀 돌 때 그 층만 매 틀 다시 그린다.
var layers: Array[HudLayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_bar = BossBarView.new()
	boss_bar.hud = self
	add_child(boss_bar)
	layers = [HudLayer.make("Badge", _paint_badge, _badge_key, _badge_busy),
		HudLayer.make("Controls", _paint_controls, _controls_key, _controls_busy),
		HudLayer.make("Status", _paint_status, _status_key, _always_busy),
		HudLayer.make("Waves", _paint_waves, _waves_key, _waves_busy),
		HudLayer.make("Top", _paint_top, _top_key, _always_busy)]
	for i in layers.size():
		layers[i].phase = float(i) / layers.size()
		add_child(layers[i])
	layers[1].add_child(SkillStepMarks.make(self))  # 단추 위 패 점: 바뀔 때만 그린다


func _process(delta: float) -> void:
	_tick_wave_track(delta)
	# 패 고르기·멈춤 동안은 띠를 그리지 않으니 시간도 세지 않는다 (안 보인 채 지나가지 않게)
	var banner_blocked := stage_title_alpha() > 0.0 or banner_hold or FxLayer.numbers_hidden or get_tree().paused
	_wave_banner.tick(delta, banner_blocked, hold_stage_title)
	if stage_title_alpha() > 0.0:  # 첫 띠가 위 1/3을 덮는 동안 첫 예고를 미룬다 (사용자 12-07 "저 위에서 뜬금없이")
		TellUnderUi.hold_attacks(get_tree(), STAGE_TITLE_TIME - state.elapsed + stage_title_from)
		TellUnderUi.mark_banner(self)
	badge.player = player
	badge.level_wait = badge.level_t > 0.0 and _big_text_up()
	badge.tick(delta)


## "경지 오름"과 같은 높이의 큰 글이 떠 있나: 구역 이름, 우두머리 띠·소개 카드 (경지 오름은 그 뒤에 뜬다, 12-28 겹침), 필살 답 글, '광폭 · 무적' (12-29).
func _big_text_up() -> bool:
	var bb := get_node_or_null(^"../BossBanner") as BossBanner
	return ZoneHopView.naming() or BigBeatCueView.word_up() or BossFrenzyMark.word_up() or (bb != null and bb.banner_visible())


## 바뀌면 바로 다시 그리는 값 (층마다 그 층이 그리는 것만). 우두머리 체력은 BossBarView가 따로.
func _playing() -> bool:
	return state.is_playing() if state else false


func _badge_key() -> Array:
	return [player.health.current if player and player.health else 0, state.kills if state else 0, _playing(),
		roundi(player.rally.pool) if player else 0,  # 되찾기 몫이 줄면 다시 그림 (광개토 G안)
		badge.guard_count() if player else Vector2i.ZERO]  # 막기 수


func _status_key() -> Array:
	return [state.kills if state else 0, _playing()]


func _controls_key() -> Array:
	var sc := controller.skill_caster if controller else null
	return [player.dash.charges if player and player.dash else 0, roundi(player.dash.empty_gate.pulse() * 20.0) if player and player.dash else 0, sc.preview_slot() if sc else -1,
		sc.is_counter_shut() if sc else false, _playing()]


func _waves_key() -> Variant:
	return _playing()


func _top_key() -> Variant:
	return _playing()


## 모든 층이 매 틀 다시 그리는 때: 판 끝(결과 화면)·멈춤.
func _always_busy() -> bool:
	return (state and not state.is_playing()) or (is_inside_tree() and get_tree().paused)


func _badge_busy() -> bool:
	return badge.hurt_t > 0.0 or badge.level_t > 0.0 or badge.card_pulse > 0.0 or badge.guard_t > 0.0 or badge.big.lost_end() >= 0.0 or badge.low.fading(badge.hp_ratio()) \
		or _always_busy()


func _controls_busy() -> bool:
	var sc := controller.skill_caster if controller else null
	return _always_busy() or (player != null and player.dash != null and player.dash.empty_gate.pulse() > 0.0) or (sc != null and (sc.counter_time_left() > 0.0 or (sc.input and sc.input.state == SkillInput.State.CHARGING)))


func _waves_busy() -> bool:
	return _wave_banner.is_showing() or _wave_flash > 0.0 or stage_title_alpha() > 0.0 or _always_busy()


## 어느 층이든 매 틀 다시 그리는 연출 중이면 true (BossBarView도 이때는 매 틀: 전에 Hud 하나였을 때와 같게).
func animating() -> bool:
	return _animating()


## 매 틀 움직여야 하는 연출 중 (물결 알림·무대 이름·맞음 흔들림·경지 오름·반격 알림·기 모으기·판 끝·멈춤).
func _animating() -> bool:
	return _badge_busy() or _controls_busy() or _waves_busy()


## 물결이 곧 시작됨 (EnemySpawner.wave_announce): 크게 알리고, 위쪽 점도 그 점에서 번진다.
## 물결 끝 글 (RunOffers.on_breather, 장면 끝 박자 동안).
func on_wave_clear(index: int) -> void:
	_wave_banner.request_clear(index, _wave_data(index))


func on_wave_announce(index: int, elite: bool) -> void:
	_wave_banner.request(index, elite, _wave_data(index))
	_wave_flash = 1.0
	_wave_flash_at = index


func _wave_data(index: int) -> WaveData:
	var r := _wave_runner()
	return r.data.waves[index] if r and index >= 0 and index < r.data.waves.size() else null


func _wave_runner() -> WaveRunner:
	return spawner.waves if spawner and is_instance_valid(spawner) else null


## 끝낸 물결이 늘면 번짐 시작, 시간과 함께 줄인다.
func _tick_wave_track(delta: float) -> void:
	_wave_clock += delta
	var cleared := WaveTrack.cleared_count(_wave_runner())
	if cleared > _wave_prev_cleared:
		_wave_flash = 1.0
		_wave_flash_at = cleared - 1
	_wave_prev_cleared = cleared
	_wave_flash = maxf(_wave_flash - delta / maxf(InkUiStyle.default().wave_flash_time, 0.05), 0.0)


## 조작 안내 중에는 숨긴다 (연습 상대만 나오고 물결이 아니라서).
func wave_track_visible() -> bool:
	return _wave_runner() != null and not hold_stage_title and state != null and state.is_playing()


func _draw_wave_track(c: CanvasItem) -> void:
	if not wave_track_visible():
		return
	var runner := _wave_runner()
	var cx := (BossBarDrawer.TOP_FREE.x + size.x - 70.0) * 0.5  # 우두머리 막대와 같은 가운데
	WaveTrackDrawer.draw(c, WaveTrack.kinds(runner.data), WaveTrack.states(runner), WaveTrack.shown_number(runner),
		cx, _wave_flash, _wave_flash_at, _wave_clock, size.x)


## 위쪽 띠의 주인 (BossBarOwner: 대장, 없으면 겨눈 중장). 없으면 null.
func boss() -> Enemy:
	var list: Array = get_tree().get_nodes_in_group(Enemy.BOSS_GROUP) if is_inside_tree() else []
	_bar_owner = BossBarOwner.pick(list, BossBarOwner.struck_by(player), _bar_owner if is_instance_valid(_bar_owner) else null,
		player.global_position if player else Vector2.ZERO)
	return _bar_owner


func _paint_badge(c: CanvasItem) -> void:
	if player:
		badge.player = player
		badge.progress = progress
		badge.draw(c, state.kills if state else 0)
		if spawner:  # 고른 난이도 작은 인장 (초상 오른쪽 위, 읽기 전용, 12-08)
			DifficultyLook.hud_seal(c, spawner.difficulty_mode)


## 처치·시간 글: 기술 단추(반격 때 화면 가장자리 띠)보다 위 — 전과 같은 차례.
func _paint_status(c: CanvasItem) -> void:
	if state:
		_draw_status(c)


func _paint_controls(c: CanvasItem) -> void:
	if player:
		_draw_dash_pips(c)
	if controller and controller.skill_caster:
		SkillButtonDrawer.draw(c, controller, get_theme_default_font())


func _paint_waves(c: CanvasItem) -> void:
	if state:
		_draw_wave_track(c)
		_draw_stage_title(c)
		if not FxLayer.numbers_hidden:  # 패 고르기 화면 동안 숨김 (SealChoice.BATTLE_TEXT 와 같은 때)
			_wave_banner.draw(c, size)


func _paint_top(c: CanvasItem) -> void:
	if show_touch_debug and GameSettings.show_stats and controller:
		_draw_touch_debug(c)
	if state and not state.is_playing() and not result_hold:  # 쓰러지는 한 박자(DeathBeat) 동안은 숨김
		ResultDrawer.draw(self, c)


## 조작 안내 중에는 무대 문구를 띄우지 않는다 (시간이 멈춰 있어 안 사라지고 연습 상대를 가린다). 끝나면 처음부터.
var hold_stage_title: bool = false


## 물결 시작 알림 띠가 지금 그려지는 중 (연타 글씨가 그 위에 겹치지 않게 숨는다).
func wave_banner_showing() -> bool:
	return _wave_banner.is_showing()


## 물결 시작 알림이 떠 있거나 뜰 차례 (영웅 대사가 그 띠와 겹치지 않게 기다린다).
func wave_banner_busy() -> bool:
	return _wave_banner.is_showing() or _wave_banner.is_pending()


## 전장 이름 띠를 세기 시작한 판 시각 (전장을 이어 가는 판은 둘째 전장부터 0이 아니다), 칸 알림을 미루는 중인가 (적장 사냥).
var stage_title_from := 0.0
var banner_hold := false


## 떠 있는 물결 끝 글을 거둔다.
func drop_wave_clear() -> void:
	_wave_banner.drop_clear()


## 무대 시작 문구: 연도 · 전장 이름 · 한 줄 설명. 처음 STAGE_TITLE_TIME초, 끝 1초 동안 흐려진다.
func stage_title_alpha() -> float:
	if stage == null or state == null or not state.is_playing() or hold_stage_title:
		return 0.0
	return clampf(STAGE_TITLE_TIME - state.elapsed + stage_title_from, 0.0, 1.0)


func _draw_stage_title(c: CanvasItem) -> void:
	var a := stage_title_alpha()
	if a <= 0.0:
		return
	var y := size.y * 0.3
	var band := Rect2(0, y - 92, size.x, 190)
	a *= TellUnderUi.alpha_for(c, band)  # 밑에 예고가 있으면 옅게 (띠 동안엔 예고를 미루지만 이미 시작한 것·과녁)
	c.draw_rect(band, Color(UiStyle.LACQUER, 0.55 * a))  # 0.8 → 0.55: 밑의 적이 비쳐 보이게
	c.draw_line(band.position, Vector2(band.end.x, band.position.y), Color(UiStyle.GOLD, a), 2.0)
	c.draw_line(Vector2(0, band.end.y), band.end, Color(UiStyle.GOLD, a), 2.0)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y - 46), stage.year_label, 30, Color(UiStyle.PAPER, a), size.x)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(0, y + 30), stage.title, 84, Color(UiStyle.GOLD, a), size.x)
	UiStyle.gold_rule(c, Vector2(size.x * 0.5, y + 50), size.x * 0.22, a)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(0, y + 82), stage.entry_line(player.hero.display_name if player and player.hero else ""), UiStyle.BODY_PX, Color(UiStyle.PAPER, 0.9 * a), size.x,
		Color(0, 0, 0, 0.6 * a), 4)


func _draw_status(c: CanvasItem) -> void:
	var font := get_theme_default_font()
	var t := "%d" % ceili(state.time_left())
	if state.survive_time <= 0.0:  # 런: 지난 시간 (분:초)
		t = "%d:%02d" % [floori(state.elapsed / 60.0), floori(state.elapsed) % 60]
	if progress == null:
		_ink_text(c, font, Vector2(16, 200), Loc.t("처치 %d") % state.kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
	# 위쪽 가운데는 우두머리 띠 자리: 시간은 톱니 단추 아래
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(size.x - 112, 196), t, 34, UiStyle.PAPER, 120, Color(0, 0, 0, 0.85), 6)


## 내닫기 충전: 먹 붓 고리 칸 (영웅 체력 띠와 같은 먹·금). 찬 칸 = 금빛 번짐이 속을 채움,
## 차는 중 = 고리를 따라 금빛 호가 도는 빈 칸, 빈 칸 = 옅은 먹 고리만.
func _draw_dash_pips(cv: CanvasItem) -> void:
	var d := player.dash
	var st := InkUiStyle.default()
	var origin := Vector2(48, size.y - 64)
	var cue := d.empty_gate.pulse()  # 칸이 비어 튕긴 순간: 빈 점들이 짧게 흔들리고 금빛이 돈다 (DashEmptyCueData)
	var cd := DashEmptyCueData.get_default() if cue > 0.0 else null
	for i in d.max_charges:
		var c := origin + Vector2(i * 56, 0)
		if cd and i >= d.charges:
			c.x += sin((1.0 - cue) * TAU * cd.pip_shakes) * cd.pip_shake_px * cue
		var r := st.pip_radius
		if i < d.charges:
			InkPaint.wash(cv, c, r * st.pip_fill_scale, st.pip_gold)
			InkPaint.ring(cv, c, r, st.pip_ring)
			cv.draw_arc(c, r * 0.9, 0.0, TAU, 24, Color(st.pip_gold, 0.9), 2.0)  # 찼다: 금 테두리가 한 바퀴 닫힘
		else:
			InkPaint.ring(cv, c, r, st.pip_empty.lerp(Ink.PAPER, cd.pip_glow * cue) if cd else st.pip_empty)  # 안은 비운 채 테두리만 한지빛으로 밝힘 (찬 칸으로 읽히지 않게)
			if cd:
				cv.draw_arc(c, r, 0.0, TAU, 24, Color(Ink.PAPER, cd.pip_glow * cue), 2.0)
			if i == d.charges:
				cv.draw_arc(c, r * 0.9, -PI / 2, -PI / 2 + TAU * d.get_recharge_ratio(), 24, Color(st.pip_gold, 0.85), 4.0)
	var sc := player.get_node_or_null("SkillCaster") as SkillCaster
	WalkBandDrawer.draw(cv, origin, d.max_charges, d.charges, 56.0, st.pip_radius, sc.dash_auto.walk if sc and sc.dash_auto else null)  # 고리·파란 칸: 걸음 기운 (긴 내닫기)


func _draw_touch_debug(c: CanvasItem) -> void:
	var t := controller.touch_input
	if t.is_active():
		var u := controller.touch_unit  # 손가락 px로 되돌림
		c.draw_arc(t.get_anchor() * u, t.full_speed_radius * u, 0, TAU, 32, Color(Ink.INK, 0.12), 2.0)
		c.draw_circle(t.get_anchor() * u, 6, Color(Ink.INK, 0.25))
		c.draw_circle(t.get_current() * u, 10, Color(Ink.INK, 0.3))
	var font := get_theme_default_font()
	var enemies := get_tree().get_nodes_in_group(Enemy.GROUP).size()
	var info := "초당 %d장 · 적 %d" % [Engine.get_frames_per_second(), enemies]
	if controller.dash_note != "":
		_ink_text(c, font, Vector2(16, size.y - 140), controller.dash_note, HORIZONTAL_ALIGNMENT_LEFT, size.x - 32, 20)
	_ink_text(c, font, Vector2(16, size.y - 110), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)


## 한지 바탕 위 글자: 먹색 + 종이색 테두리.
func _ink_text(c: CanvasItem, font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, size_px: int) -> void:
	text = Loc.t(text)
	c.draw_string_outline(font, pos, text, align, width, size_px, 5, Color(Ink.PAPER, 0.9))
	c.draw_string(font, pos, text, align, width, size_px, Color(Ink.INK, 0.9))


## 경지가 오른 순간 (RunProgress.leveled_up): 고리·도장 번쩍 + "경지 오름" + "패 +1". 싸움은 멈추지 않는다.
func on_level_up(level: int) -> void:
	badge.on_level_up(level)


## 점수가 들어옴 (RunProgress.scored): 띠 반짝, 행동 점수는 작은 글씨.
func on_scored(kind: StringName, amount: int) -> void:
	badge.on_scored(kind, amount)


## 숨 고르기에서 카드를 꺼냄.
func cards_used(_n: int) -> void:
	badge.on_cards_used()
