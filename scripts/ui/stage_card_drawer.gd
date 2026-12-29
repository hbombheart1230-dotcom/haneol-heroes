class_name StageCardDrawer
extends RefCounted
## 전장 패 하나 (StageSelect가 그린다): 왼쪽 무대 그림(StageTheme.card_art, 없으면 먹 동그라미), 연도·이름·한 줄,
## 오른쪽 상태 도장 — 이김(인주색 도장), 출전(금빛 단추), 잠김(어둡게 + 자물쇠 대신 "잠김"), 곧 열림(이름 없이도 성립).
## 아래 기록 한 줄 (그 영웅의 가장 높은 경지 · 가장 빨리 이긴 시간, GameSettings.stage_records).
## glow ≥ 0이면 패 테두리가 금빛으로 숨 쉬고 (새로 열린 다음 전장), start면 "여기서 시작" (처음 하는 사람).
## seal이 있으면 (깬 패의 다음 단계, StageCardSeal) 오른쪽 칸은 작은 이김 도장 + 인장 단추 + 보상 점 (지도 칸 점은 뺀다).
## 상태 s·도장 먹 stamp은 고른 난이도로 본 것 (StageSelect.shown_state·DifficultyLook.stamp_ink, 사용자 12-08).

const INK_RED := Color(0.66, 0.12, 0.1)
## 그림 폭과 글 왼쪽 (패 왼쪽에서). 글은 덧글 한 줄 · 이름 · 풀이 두 줄까지 · 기록 한 줄, 한 묶음으로 세로 가운데 (base_y).
const ART_W := 178.0
const TEXT_X := 14.0 + ART_W + 22.0
const NAME_PX := 54
## 글 묶음의 줄 간격 (밑줄에서 다음 밑줄): 맨 위 → 덧글 → 이름 → 풀이 → 둘째 줄, 마지막 풀이 → 기록, 맨 아래 여백.
const HEAD_UP := 19.0
const NAME_STEP := 52.0
const LINE_GAP := 43.0
const LINE_STEP := 32.0
const RECORD_STEP := 40.0
const FOOT := 8.0
const STATE_UP := 20.0  ## 출전 단추·도장을 칸 가운데에서 올리는 만큼 (아래 지도 칸 점·글 자리)


## 순수: 패 안에서 글·도장·단추가 쓰는 자리 — 폭은 그대로, 높이는 CARD_H, 세로 가운데. 두 번 불러도 같다.
static func core(card: Rect2) -> Rect2:
	var h := minf(card.size.y, StageSelect.CARD_H)
	return Rect2(card.position.x, roundf(card.get_center().y - h * 0.5), card.size.x, h)


## 순수: 풀이가 lines줄이고 기록 줄이 있거나 없을 때 [덧글, 이름, 풀이 첫 줄, 기록]의 밑줄 y — 묶음이 r의 세로 가운데.
static func base_y(r: Rect2, lines: int, record: bool) -> PackedFloat32Array:
	var last := NAME_STEP + LINE_GAP + LINE_STEP * (maxi(lines, 1) - 1)
	var h := HEAD_UP + last + (RECORD_STEP if record else 0.0) + FOOT
	var y := roundf(r.get_center().y - h * 0.5 + HEAD_UP)
	return PackedFloat32Array([y, y + NAME_STEP, y + NAME_STEP + LINE_GAP, y + last + RECORD_STEP])


## 순수: 크기 ts의 그림에서 칸 box를 꽉 채우게 잘라 쓸 자리 (비율 그대로, focus = 가운데로 둘 곳 0~1).
static func cover(ts: Vector2, box: Vector2, focus: Vector2 = Vector2(0.5, 0.5)) -> Rect2:
	var s := box * minf(ts.x / maxf(box.x, 1.0), ts.y / maxf(box.y, 1.0))
	return Rect2((ts * focus - s * 0.5).clamp(Vector2.ZERO, ts - s), s)


static func draw(c: CanvasItem, r: Rect2, owner: HeroData, player: HeroData, p: CampaignProgress, i: int,
		s: CampaignProgress.State, pressed: bool, glow: float = -1.0, start: bool = true,
		seal: DifficultyData = null, seal_pressed: bool = false, stamp: Color = INK_RED, level: int = 0, closed_note: String = "", shut: bool = false) -> void:
	var slot: CampaignSlot = owner.campaign.slots[i]
	var st := p.stage_of(slot.id)
	var lit := s == CampaignProgress.State.OPEN or s == CampaignProgress.State.CLEARED
	var card := r
	r = core(card)  # 커진 패에서도 글·도장·점은 예전 높이의 줄 사이를 지키고 가운데에 (그림과 테두리만 커진다)
	if glow >= 0.0:
		for k in 3:
			c.draw_rect(card.grow(4.0 + k * 4.0), Color(UiStyle.GOLD, (0.35 - k * 0.1) * (0.4 + 0.6 * glow)), false, 4.0)
	UiStyle.press_panel(c, card, pressed and lit, UiStyle.GOLD if lit else UiStyle.GOLD_DIM)
	var art := Rect2(card.position + Vector2(14, 14), Vector2(ART_W, card.size.y - 28))
	if st and st.card_art:
		var tex := st.card_art
		var ts := tex.get_size()
		c.draw_texture_rect_region(tex, art, cover(ts, art.size), Color(1, 1, 1) if lit else Color(0.32, 0.3, 0.3))
	else:  # 아직 그림 없는 전장: 먹 동그라미
		c.draw_rect(art, Color(0.12, 0.1, 0.09))
		c.draw_arc(art.get_center(), art.size.x * 0.32, 0.0, TAU, 40, Color(Ink.PAPER, 0.18), 10.0)
	c.draw_rect(art, UiStyle.GOLD if lit else UiStyle.GOLD_DIM, false, 2.0)
	var x := card.position.x + TEXT_X
	var year := st.year_label if st else slot.year_label
	var title := st.title if st else slot.title
	var col := UiStyle.GOLD if lit else Color(UiStyle.PAPER, 0.45)
	var room := r.end.x - 150.0 - x  # 오른쪽 이김 도장·칸 앞까지 (맨 윗줄은 도장보다 위라 패 끝까지)
	var head_line := Loc.t("%d번째 전장%s") % [i + 1, "  ·  " + Loc.t(year) if year != "" else ""]
	var line := ""  # 이름 아래 풀이 (두 줄까지)
	var ink := Color(UiStyle.PAPER, 0.8 if lit else 0.6)
	if s == CampaignProgress.State.LOCKED:  # 왜 잠겼는지 카드에 바로 (고른 난이도에서 닫힌 패는 그 까닭)
		line = closed_note if closed_note != "" else "앞 전장을 이기면 열립니다"
		ink.a = 0.7
	elif seal and shut:  # 이겨서 다음 단계 차례인데 전체판에서 열린다 (자물쇠 인장)
		line = StageCardSeal.shut_line(seal)
		ink = Color(UiStyle.GOLD, 0.9)
	elif st and st.subtitle != "":
		line = st.entry_line(player.display_name if player else owner.display_name).split("\n")[0]
	var got := UpgradeCards.wrap_fit(UiStyle.BODY_FONT, line, UiStyle.BODY_PX, room, 2, UiStyle.NOTE_PX) if line != "" else [[], 0]
	var ys := base_y(r, got[0].size(), StageCardRecord.shown(player, slot.id, level))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, ys[0]), head_line, UiStyle.NOTE_PX,
		Color(UiStyle.PAPER, 0.7 if lit else 0.4), -1, Color(0, 0, 0, 0.6), 3)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(x, ys[1]), title if title != "" else "· · ·",
		UiStyle.fit_px(UiStyle.TITLE_FONT, title, NAME_PX, room, UiStyle.HEAD_PX), col, -1)
	for k in got[0].size():
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(x, ys[2] + k * LINE_STEP), got[0][k], got[1], ink, -1, Color(0, 0, 0, 0.6), 3)
	StageCardRecord.draw(c, Vector2(x, ys[3]), player, slot.id, level)  # 고른 난이도의 가장 빠른 시간·인장·두루마리 (12-08)
	if seal:
		StageCardSeal.draw(c, r, seal, seal_pressed, LookTier.of(player.id) if player else 0, stamp, shut)
	else:
		_draw_state(c, Rect2(r.end.x - 140, r.position.y + 40, 120, r.size.y - 80), s, stamp)
		StageCardTier.draw_pips(c, r, i + 1, lit)  # 지도 칸 1·2·3
	if glow >= 0.0 and start:
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.end.x - 140, r.position.y + 46), "여기서 시작", UiStyle.NOTE_PX,
			Color(UiStyle.GOLD, 0.6 + 0.4 * glow), 120, Color(0, 0, 0, 0.7), 4)


## 기록 한 줄: "가장 높은 경지 7 · 가장 빨리 3:52" (없으면 "").
static func record_line(player: HeroData, id: StringName) -> String:
	var r: Dictionary = GameSettings.record_of(player.id, id) if player else {}
	if r.is_empty() or int(r.get("level", 0)) <= 0:
		return ""
	var out := Loc.t("가장 높은 경지 %d") % int(r["level"])
	var t := float(r.get("time", 0.0))
	if t > 0.0:
		out += Loc.t("  ·  가장 빨리 %d:%02d") % [floori(t / 60.0), floori(t) % 60]
	return out


static func _draw_state(c: CanvasItem, r: Rect2, s: CampaignProgress.State, stamp: Color = INK_RED) -> void:
	var ctr := r.get_center() - Vector2(0, STATE_UP)
	if s != CampaignProgress.State.OPEN:
		ctr.y -= 6.0  # 도장·"잠김" 글이 아래 칸 점에 닿지 않게
	match s:
		CampaignProgress.State.CLEARED:  # 인주 도장
			c.draw_rect(Rect2(ctr - Vector2(46, 46), Vector2(92, 92)), Color(stamp, 0.9))
			c.draw_rect(Rect2(ctr - Vector2(40, 40), Vector2(80, 80)), Color(Ink.PAPER, 0.85), false, 3.0)
			UiStyle.text(c, UiStyle.TITLE_FONT, ctr + Vector2(-46, 15), "이김", 40, Ink.PAPER, 92, Color(0, 0, 0, 0.0), 0)
		CampaignProgress.State.OPEN:
			UiStyle.button(c, Rect2(ctr - Vector2(60, 34), Vector2(120, 68)), "출전 〉", UiStyle.BUTTON_PX)
		CampaignProgress.State.LOCKED:
			StageCardTier.draw_lock(c, ctr + Vector2(0, -10))
			UiStyle.text(c, UiStyle.BODY_FONT, ctr + Vector2(-60, 34), "잠김", 30, Color(UiStyle.PAPER, 0.45), 120,
				Color(0, 0, 0, 0.6), 3)
		CampaignProgress.State.PAID:  # 자물쇠 + 사야 열림
			DifficultyPick.lock_icon(c, ctr + Vector2(0, -26), Color(UiStyle.GOLD, 0.9))
			var lines := UpgradeCards.wrap_lines(UiStyle.BODY_FONT, FullUnlock.LOCK_LABEL, UiStyle.NOTE_PX, 118.0, 2)
			for k in lines.size():
				UiStyle.text(c, UiStyle.BODY_FONT, ctr + Vector2(-60, 12 + k * 28), lines[k], UiStyle.NOTE_PX, Color(UiStyle.GOLD, 0.85), 120,
					Color(0, 0, 0, 0.6), 3)
		CampaignProgress.State.COMING:
			UiStyle.text(c, UiStyle.BODY_FONT, ctr + Vector2(-60, 10), "곧 열림", UiStyle.BODY_PX, Color(UiStyle.PAPER, 0.45), 120,
				Color(0, 0, 0, 0.6), 3)
