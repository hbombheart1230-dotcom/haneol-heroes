extends GdUnitTestSuite
## 정식 판처럼 잠금을 켠 채 모든 칸 (사용자 12-25 "구매랑 잠금 풀리고 이런 거 시뮬레이션은 다 끝냈어?"): 칸마다 결정에서 먼저 적은 기대값과
## 전장 고르기 화면을 실제로 눌러 받은 답을 견준다. 답 = 열림(O) · 여는 조건 안내(C) · 구매 창(B) · 구매 창 + 아직 남은 조건(BC).
## 결정: 무료 = 네 영웅의 첫 전장 + 순신 셋, 보통만 (12-02) · 앞 전장을 이겨야 다음 (12-07) · 원정·난이도는 조건 전에도 살 수 있고 조건을 먼저 보인다 (12-22) ·
## 아무것도 못 이긴 사람의 난이도 단추는 조건 한 줄만 (12-24) · 산 사람에게 구매 창은 다시 안 나온다. 표는 [lock-cell] 줄로 찍는다.

const SAVES := ["새 저장", "앞 전장만", "보통 다", "모두 다"]
const OWN := ["안 삼", "삼", "환불"]

var rig := LockRig.new()
var _picked: Array = []
var _stages: Array[StageTheme] = []
## 화면에 나온 글 (영어 확인).
var _said: Array[String] = []


func before_test() -> void:
	rig.begin()
	if _stages.is_empty():
		_stages = LockRig.stages()


func after_test() -> void:
	rig.end()


func _select(h: HeroData) -> StageSelect:
	var sel := StageSelect.new()
	sel.size = Vector2(720, 1280)
	add_child(sel)
	sel.stage_picked.connect(func(id: StringName) -> void: _picked.append(id))
	sel.open(h, CampaignProgress.new(_stages, GameSettings.hero_cleared), LockRig.heroes())
	return sel


func _save(h: HeroData, kind: int, slot: int) -> void:
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	GameSettings.cleared_stages = PackedStringArray()
	GameSettings.difficulty_id = &"normal"
	var ids := h.campaign.ids()
	for i in ids.size():
		if kind >= 2 or (kind == 1 and i < slot):
			LockRig.win(h, ids[i], 2 if kind == 3 else 0)


## 산 상태로. 환불 = 산 동안 난이도 단추와 전장을 다 열어 본 뒤 잃음 (연 기록 "~opened"와 고른 난이도가 저장에 남는다).
func _own(h: HeroData, kind: int) -> void:
	GameSettings.full_unlocked = kind == 1
	if kind == 2:
		GameSettings.full_unlocked = true
		var sel := _select(h)
		for i in 4:
			sel.press(-4)
		sel.free()
		GameSettings.difficulty_id = &"hell"
		GameSettings.full_unlocked = false


func _panel(sel: StageSelect) -> String:
	if not sel.purchase_panel.visible:
		return ""
	_said.append_array([sel.purchase_panel.reason, sel.purchase_panel.condition, sel.purchase_panel.status_line(), sel.purchase_panel.price_line()])
	var a := "BC" if sel.purchase_panel.condition != "" else "B"
	sel.purchase_panel.close()
	return a


## 난이도 단추를 그 단계가 될 때까지 눌러 보고, 되면 "", 막히면 그때의 답.
func _reach(sel: StageSelect, level: int) -> String:
	for i in 4:
		if StageCardLowered.chosen_level(sel) == level:
			return ""
		var before := StageCardLowered.chosen_level(sel)
		sel.notice = ""
		sel.press(-4)
		var p := _panel(sel)
		if p != "":
			return p
		if StageCardLowered.chosen_level(sel) <= before and StageCardLowered.chosen_level(sel) != level:
			_said.append(sel.notice)
			return "C" if sel.notice != "" else "?"
	return "?"


func _card(sel: StageSelect, i: int) -> String:
	_picked = []
	sel.notice = ""
	sel.press(i)
	if not _picked.is_empty():
		return "O"
	var p := _panel(sel)
	if p != "":
		return p
	_said.append(sel.notice)
	return "C" if sel.notice != "" else "?"


func _ask(h: HeroData, slot: int, level: int) -> String:
	var sel := _select(h)
	var got := _reach(sel, level)
	if got == "":
		got = _card(sel, slot)
	sel.free()
	return got


## 결정에서 적은 기대값. won(i, l) = i칸을 l단계로 이겼나.
func _want(h: HeroData, slot: int, level: int, own: int, save: int) -> String:
	var won := func(i: int, l: int) -> bool: return save == 3 or (l == 0 and (save == 2 or (save == 1 and i < slot)))
	var owned := own == 1
	if level == 0:
		if slot > 0 and not won.call(slot - 1, 0):
			return "C"
		return "O" if owned or slot == 0 or h.id == &"yi_sun_sin" else "B"
	var any: bool = save >= 2 or (save == 1 and slot > 0)
	if not owned:
		return "B" if any else "C"  # 이긴 전장이 하나라도 있으면 어려움이 열릴 차례
	return "O" if won.call(slot, level - 1) else "C"


func test_every_own_stage_cell() -> void:
	var bad: Array[String] = []
	var n := 0
	for h in LockRig.heroes():
		for save in SAVES.size():
			for own in OWN.size():
				var row := ""
				for slot in 3:
					for level in 3:
						_save(h, save, slot)
						_own(h, own)
						GameSettings.difficulty_id = &"normal"
						var got := _ask(h, slot, level)
						var want := _want(h, slot, level, own, save)
						n += 1
						row += " %s" % got
						if got != want:
							bad.append("%s %d장 %d단계 %s %s: 기대 %s 화면 %s" % [h.id, slot + 1, level, SAVES[save], OWN[own], want, got])
				print("[lock-cell] %s | %s | %s |%s" % [h.id, SAVES[save], OWN[own], row])
	assert_int(n).is_equal(432)
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## 환불 뒤 고른 난이도가 지옥으로 남아 있어도: 무료 칸은 보통으로 뛰고, 유료 칸은 구매 창, 원정 화면도 닫힌다. 기록은 남는다.
func test_after_a_refund_a_saved_hell_choice_runs_as_normal() -> void:
	for h in LockRig.heroes():
		_save(h, 3, 0)
		_own(h, 2)
		var sel := _select(h)
		for i in 3:
			var free := i == 0 or h.id == &"yi_sun_sin"
			assert_int(sel.shown_level(i)).override_failure_message("%s %d" % [h.id, i]).is_equal(0)
			assert_str(_card(sel, i)).override_failure_message("%s %d" % [h.id, i]).is_equal("O" if free else "B")
			assert_bool(DifficultyUnlock.cleared_at(h.id, 2).has(String(h.campaign.ids()[i]))).is_true()
			sel.show()
		sel.free()


## 원정: 영웅 × 다른 영웅의 전장 × 난이도 × 산 상태 × 제 첫 전장을 이겼나.
func test_every_expedition_cell() -> void:
	var bad: Array[String] = []
	for h in LockRig.heroes():
		for first in [false, true]:
			for own in OWN.size():
				_save(h, 0, 0)
				if first:
					LockRig.win(h, h.campaign.ids()[0])
				_own(h, own)
				GameSettings.difficulty_id = &"normal"
				var sel := _select(h)
				sel.notice = ""
				var got := "O" if sel.press(-2) else _panel(sel)
				if got == "":
					_said.append(sel.notice)
					got = "C" if sel.notice != "" else "?"
				var want := ("O" if first else "C") if own == 1 else ("B" if first else "BC")
				if got != want:
					bad.append("%s 원정 %s %s: 기대 %s 화면 %s" % [h.id, first, OWN[own], want, got])
				print("[lock-exp] %s | 첫 전장 %s | %s | %s" % [h.id, "이김" if first else "아직", OWN[own], got])
				if got == "O":
					for o in 3:  # 다른 세 영웅의 세 전장: 보통은 모두 열림, 어려움은 이 영웅이 그 전장을 보통으로 이긴 뒤
						for i in 3:
							var id := sel.view_hero.campaign.ids()[i]
							if _card(sel, i) != "O":
								bad.append("%s → %s 보통" % [h.id, id])
							sel.show()
							if _reach(sel, 1) != "C":
								bad.append("%s → %s 어려움이 이기기 전에" % [h.id, id])
						sel.press(-3)
					LockRig.win(h, sel.view_hero.campaign.ids()[2])
					if _reach(sel, 1) != "" or _card(sel, 2) != "O":
						bad.append("%s → %s 어려움이 안 열림" % [h.id, sel.view_hero.id])
					sel.show()
					if _card(sel, 0) != "C":  # 어려움을 고른 채 안 이긴 칸: 조용히 보통으로 뛰지 않는다
						bad.append("%s → %s 안 이긴 칸" % [h.id, sel.view_hero.id])
				sel.free()
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## 끝없는 싸움·적장 사냥 = 둘 다 전부 전체판 (사용자 12-25): 안 샀으면 구매 창 (남은 조건 없음), 샀으면 이긴 것이 없어도 바로 시작.
## 환불되면 잠기고 기록은 남는다.
func test_every_side_mode_cell() -> void:
	SideMode.data(SideMode.HUNT).ready = true
	for h in LockRig.heroes():
		for save in SAVES.size():
			for own in OWN.size():
				_save(h, save, 0)
				_own(h, own)
				var sel := _select(h)
				_picked = []
				GameSettings.run_records = {}
				SideRecords.submit(SideMode.data(SideMode.ENDLESS), h.id, {"t": 300.0, "k": 77, "r": 4})
				for m: StringName in SideMode.ORDER:
					var shut := own != 1
					assert_str(StageSelectSide.sub_line(SideMode.data(m), h) if shut else "").is_equal("전체판에서 열림" if shut else "")
					if shut:
						assert_bool(StageSelectSide.pick(sel, m)).is_true()
						assert_str(_panel(sel)).override_failure_message("%s %s" % [h.id, m]).is_equal("B")
					assert_bool(SideMode.start(m, h)).is_equal(not shut)
					SideMode.stop()
				assert_array(_picked).is_empty()
				if own == 1:
					StageSelectSide.pick(sel, SideMode.ENDLESS)
					assert_array(_picked).is_equal([&"survival_field"])
				assert_float(float(SideRecords.best(SideMode.ENDLESS, h.id)["t"])).is_equal(300.0)
				sel.free()
				SideMode.stop()


## 영웅 열림 차례: 순신 → 광개토 → 사임당 → 세종 (앞 영웅이 제 첫 전장을 보통으로). 사면 넷 다. 환불되면 다시 차례대로, 넷 다 연 적이 있으면 그대로.
func test_every_hero_door() -> void:
	HeroUnlock.rules_override = LockRig.ordered()
	var hs := LockRig.heroes()
	for wins in 4:
		for own in OWN.size():
			GameSettings.hero_cleared = {}
			GameSettings.level_cleared = {}
			GameSettings.heroes_all_open = false
			GameSettings.full_unlocked = own == 1
			var before := HeroUnlock.open_ids(hs)
			for i in wins:
				LockRig.win(hs[i], hs[i].campaign.ids()[0])
			HeroUnlock.after_record(before, hs)
			var scr: HeroSelect = auto_free(HeroSelect.new())
			scr.size = Vector2(720, 1280)
			add_child(scr)
			var got: Array = []
			scr.picked.connect(func(h: HeroData) -> void: got.append(h.id))
			for i in 4:
				scr.open(hs, HeroUnlock.locks(hs, _stages))
				var open := own == 1 or i <= wins
				got.clear()
				var at := scr.slot_rect(i).get_center()
				scr.handle_touch(0, at, true)
				scr.handle_touch(0, at, false)
				assert_int(got.size()).override_failure_message("%s 승 %d %s" % [hs[i].id, wins, OWN[own]]).is_equal(1 if open else 0)
				if not open:
					assert_str(scr.notice).contains("깨면 열립니다")
			assert_bool(GameSettings.heroes_all_open).is_equal(own != 1 and wins == 3)


## 사서 세종부터 해 본 사람이 환불해도: 제 첫 전장을 이긴 세종은 열려 있고 (무료 첫 전장 보통), 안 이긴 영웅은 다시 차례대로. '새로 열린' 연출은 없다.
func test_a_hero_with_a_first_win_stays_open_after_a_refund() -> void:
	HeroUnlock.rules_override = LockRig.ordered()
	var hs := LockRig.heroes()
	GameSettings.heroes_all_open = false
	GameSettings.full_unlocked = true
	var se := hs[3]
	LockRig.win(se, se.campaign.ids()[0], 1)
	LockRig.win(se, se.campaign.ids()[1])
	GameSettings.full_unlocked = false
	assert_array(Array(HeroUnlock.open_ids(hs))).is_equal(["yi_sun_sin", "sejong"])
	assert_str(String(HeroUnlock.pending_reveal(hs))).is_empty()
	assert_bool(HeroUnlock.locks(hs, _stages).has("sejong")).is_false()
	GameSettings.difficulty_id = &"normal"
	assert_str(_ask(se, 0, 0)).is_equal("O")
	assert_str(_ask(se, 1, 0)).is_equal("B")
	assert_str(_ask(se, 0, 1)).is_equal("B")
	GameSettings.hero_cleared = {}  # 둘째 전장만 이긴 기록으로는 안 열린다
	GameSettings.level_cleared = {}
	LockRig.win(se, se.campaign.ids()[1])
	assert_bool(HeroUnlock.is_open(se, hs)).is_false()


## 난이도 단추 위 글은 눌렀을 때의 답과 같은 말: 아직 못 이겼으면 여는 조건, 살 차례면 전체판, 샀으면 조건.
func test_the_line_over_the_difficulty_button_says_what_the_tap_says() -> void:
	for h in LockRig.heroes():
		for save in SAVES.size():
			for own in OWN.size():
				_save(h, save, 0)
				_own(h, own)
				GameSettings.difficulty_id = &"normal"
				var sel := _select(h)
				var shut := DifficultyPick.next_locked(h, h, sel.progress)
				if shut:
					var line := DifficultyPick.lock_line(shut, sel.progress)
					var got := _reach(sel, shut.level)
					assert_bool(line.contains(FullUnlock.LOCK_LABEL)).override_failure_message("%s %s %s" % [h.id, SAVES[save], OWN[own]]).is_equal(got.begins_with("B"))
					if got == "C":
						assert_bool(line.contains(shut.unlock_hint)).is_true()
				sel.free()


## 영어 화면: 위 칸들이 내는 안내와 구매 창 글에 한글이 없다.
func test_english_answers_have_no_korean() -> void:
	Loc.apply(Loc.EN)
	_said = []
	for h in LockRig.heroes():
		for save in SAVES.size():
			for own in OWN.size():
				for slot in 3:
					for level in 3:
						_save(h, save, slot)
						_own(h, own)
						GameSettings.difficulty_id = &"normal"
						_ask(h, slot, level)
				_save(h, save, 0)
				_own(h, own)
				var sel := _select(h)
				sel.press(-2)
				_said.append(sel.notice)
				_panel(sel)
				if own != 1:
					for m: StringName in SideMode.ORDER:
						StageSelectSide.pick(sel, m)
						_panel(sel)
						_said.append(StageSelectSide.sub_line(SideMode.data(m), h))
				sel.free()
	var bad := {}
	for s in _said:
		if LockRig.korean(s):
			bad[s] = true
	assert_int(_said.size()).is_greater(200)
	assert_dict(bad).override_failure_message(str(bad.keys())).is_empty()


## 적장 사냥의 난이도는 단추에 보이는 그대로 (전엔 첫 칸 전장이 안 이긴 곳이면 말없이 보통).
func test_hunt_runs_at_the_difficulty_on_the_button() -> void:
	var yi := LockRig.hero("yi_sun_sin")
	_save(yi, 2, 0)
	GameSettings.full_unlocked = true
	GameSettings.difficulty_id = &"hard"
	var stub: FakeMain = auto_free(FakeMain.new())
	stub.stages = _stages
	stub.heroes = LockRig.heroes()
	stub.player = auto_free(Player.new())
	stub.player.hero = yi
	for i in 12:
		assert_bool(FoeHunt.start(stub, yi)).is_true()
		assert_str(String(FoeHunt.difficulty_id)).is_equal("hard")
	GameSettings.full_unlocked = false  # 환불 뒤에는 보통
	FoeHunt.start(stub, yi)
	assert_str(String(FoeHunt.difficulty_id)).is_equal("normal")


## 끝없는 싸움도 단추에 보이는 난이도로 (전엔 그 전장이 누구의 칸도 아니라 늘 말없이 보통).
func test_endless_runs_at_the_difficulty_on_the_button() -> void:
	var yi := LockRig.hero("yi_sun_sin")
	_save(yi, 2, 0)
	GameSettings.full_unlocked = true
	var stub: FakeMain = auto_free(FakeMain.new())
	stub.stages = _stages.duplicate()
	stub.heroes = LockRig.heroes()
	stub.player = auto_free(Player.new())
	stub.player.hero = yi
	for id: StringName in [&"normal", &"hard"]:
		GameSettings.difficulty_id = id
		assert_bool(SideMode.start(SideMode.ENDLESS, yi)).is_true()
		assert_str(String(RunPick.run_stage_id(stub))).is_equal("survival_field")
		assert_str(String(RunPick.open_difficulty_id(stub))).is_equal(String(id))
	GameSettings.difficulty_id = &"hell"  # 아직 안 열린 난이도면 단추처럼 열린 것 중 가장 높은 것
	assert_str(String(RunPick.open_difficulty_id(stub))).is_equal(String(DifficultyUnlock.effective_id(&"hell", yi, yi, CampaignProgress.new(_stages, GameSettings.hero_cleared))))


class FakeMain extends Node:
	var stages: Array[StageTheme] = []
	var heroes: Array[HeroData] = []
	var player: Player
