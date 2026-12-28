class_name BotCardPick
extends RefCounted
## 패 고르는 손 (12-22 메인 ②): HH_BOT_CARDS=first|damage|random. 비거나 모르는 값 = first (예전 봇 그대로, 늘 첫 장).
## damage = 패의 데이터(StatMod target·property·op·value)만 보고 '피해를 바로 늘리는' 패 먼저 (docs/design/player_panel.md 12절에 사전 등록).
##   2점: 한 번에 주는 피해·타수·친 뒤 남는 것의 길이 (HIT_PROPS, 또는 이름에 damage) — 늘리는 쪽일 때
##        또는 치는 빠르기 (RATE_PROPS: 간격·모으기 시간) — 줄이는 쪽일 때
##   1점: 넓이 (AREA_PROPS) — 늘리는 쪽일 때
##   0점: 그 밖 (밀쳐 내기·반격 창·내닫기 숨·막기·걸음·약초 등)
##   패 점수 = 그 패 StatMod 점수의 최댓값. 가장 높은 패, 같으면 앞에 놓인 패.
## random = BotRng 열쇠 (&"card", [이 판 몇 번째 고르기]) — 다른 봇 판단·게임 난수(FightRng)를 밀지 않는다.

const HIT_PROPS := [&"damage", &"last_bonus_damage", &"beats", &"hit_count", &"cuts", &"extra_cuts", &"extra_waves",
	&"radial_blades", &"finish_blades", &"counter_follow_ratio", &"follow_after_ratio", &"recut_time", &"path_time", &"leave_path_time", &"shade_ratio",
	# 32 변형 (한 번에 주는 피해): 순신 회전·검기 폭풍, 광개토·세종 변형 몫
	&"bite_reach", &"finish_ratio", &"shatter_k", &"rock_ratio", &"seal_ratio", &"gale_ratio", &"stamp_ratio", &"rain_ratio", &"dive_ratio", &"gather_ratio", &"turn_ratio", &"stab_ratio", &"unroll_ratio", &"clamp_ratio", &"branch_ratio", &"pop_ratio"]
const RATE_PROPS := [&"melee_interval", &"ranged_interval", &"full_charge_time", &"cooldown"]
## many = 12-25 메인 30: 눈에 보이는 '몇 번 더' 먼저 (2점), 넓이 (1점), 그 밖 0. 기준 표(damage)는 그대로 둔다 (지금까지의 봇 숫자와 이어짐).
const COUNT_PROPS := [&"bites", &"count", &"max_alive", &"hit_count", &"beats", &"cuts", &"extra_cuts", &"extra_waves", &"radial_blades",
	&"finish_blades", &"spill_bites", &"echo_ratio", &"rebloom"]
const AREA_PROPS := [&"reach_add", &"radius", &"width", &"length", &"cone_deg", &"ink_reach", &"cut_len_k", &"rift_len", &"field_spread"]

## 손 봇이 켜져 있으면 손 표의 cards 칸 (HH_BOT_CARDS가 있으면 그것이 덮어씀 — BotHands), 아니면 HH_BOT_CARDS.
static func mode() -> String:
	var m := BotHands.s("cards") if BotHands.ON else OS.get_environment("HH_BOT_CARDS")
	return m if m in ["damage", "random", "branch", "many", "taste"] else "first"


## HH_BUILD=<갈래 id> (다른 세션의 tests/build_pick.gd BuildPick과 같은 규칙, 12-22): 내놓은 패에 그 갈래가 있으면 그 장이 먼저.
## 없으면 -1 → 손의 고르기(mode)로. 약한·센 패 한 벌을 일부러 만들 때 쓴다 (와키).
static func branch_index(choices: Array, want: StringName) -> int:
	if want == &"":
		return -1
	for i in choices.size():
		if choices[i] != null and StringName(choices[i].get("branch")) == want:
			return i
	return -1


## 고르기 한 번. r = 그 판의 사전 (판마다 새로 — 첫 고르기에서 셈을 0으로, [vs-cards] strategy 칸을 이 손으로).
static func pick(sc: SealChoice, r: Dictionary, wave: String = "") -> void:
	if frozen(wave, OS.get_environment("HH_BOT_CARDS_STOP")):
		blank(sc, r)
		return
	if not r.has("_card_n"):
		r["_card_n"] = 0
		(r.get("_meta", {}) as Dictionary)["cards"] = mode() + ("+" + OS.get_environment("HH_BUILD") if OS.get_environment("HH_BUILD") != "" else "")
	var i := branch_index(sc.choices, StringName(OS.get_environment("HH_BUILD")))
	if i < 0 and mode() == "taste":  # 봇 17: 화면의 점(지금 찬 칸)을 보고 사람마다 다르게
		var n := int(r["_card_n"])
		var cards: UpgradeCards = sc.cards
		i = BotCardTaste.choose(BotHands.P, BotPersona.index_of(BotHands.NAME), sc.choices, cards.build if cards else null, cards.gain if cards else 1,
			func(k: int) -> float: return BotRng.f(&"card_taste", [n, k]))
	elif i < 0:
		i = choose(sc.choices, mode(), int(r["_card_n"]))
	note_branch(sc.choices[i] if i < sc.choices.size() else null, int(r["_card_n"]))
	r["_card_n"] = int(r["_card_n"]) + 1
	VsTally.note_cards(r, sc.choices, i)
	sc.pick(i)


## 순수: 패를 묶었나 — HH_BOT_CARDS_STOP=<n>이면 n번째 물결부터 (대장전 포함) 고르기가 빈 패가 된다 (물결 앞 상태로 묶어 패 몫을 재는 짝 런, 12-24 메인).
static func frozen(wave: String, stop: String) -> bool:
	if not stop.is_valid_int():
		return false
	return wave == "boss" or (wave.begins_with("w") and wave.substr(1).is_valid_int() and int(wave.substr(1)) >= int(stop))


## 빈 패를 고른 것으로 친다: 게임의 고르기 흐름(경지 몫 쓰기·다음 고르기)은 그대로 돌고 값은 아무것도 안 바뀐다. 경지 오름 회복은 건드리지 않는다.
static func blank(sc: SealChoice, r: Dictionary) -> void:
	var u := UpgradeDef.new()
	u.id = &"bot_blank"
	var was_major := sc.major
	r["blank"] = int(r.get("blank", 0)) + 1
	(r.get("_meta", {}) as Dictionary)["cards"] = mode() + "+stop" + OS.get_environment("HH_BOT_CARDS_STOP")
	sc.close()
	sc.chosen.emit(u, was_major)


static func choose(choices: Array, how: String, serial: int) -> int:
	if choices.is_empty():
		return 0
	if how == "random":
		return mini(int(BotRng.f(&"card", [serial]) * choices.size()), choices.size() - 1)
	if how == "branch":  # 봇 12: 한 갈래로 모으는 손 — 지금까지 가장 많이 고른 갈래가 나오면 그 장, 없으면 무작위
		var bi := branch_index(choices, top_branch())
		return bi if bi >= 0 else choose(choices, "random", serial)
	if how != "damage" and how != "many":
		return 0
	var best := 0
	var best_s := -1
	for i in choices.size():
		var s := score(choices[i], how == "many")
		if s > best_s:
			best = i
			best_s = s
	return best


## 갈래 → 고른 수 (이 판).
static var _picked := {}


static func note_branch(u: Variant, serial: int) -> void:
	if serial == 0:
		_picked.clear()
	var b := StringName(u.get("branch")) if u != null and u.get("branch") != null else &""
	if b != &"":
		_picked[b] = int(_picked.get(b, 0)) + 1


## 순수에 가까움: 가장 많이 고른 갈래 (같으면 먼저 고른 것), 없으면 빈 이름.
static func top_branch() -> StringName:
	var best := &""
	for b: StringName in _picked:
		if best == &"" or int(_picked[b]) > int(_picked[best]):
			best = b
	return best


static func score(u: Resource, many: bool = false, by_row: bool = BotHands.V17) -> int:
	if by_row and u.get("row") != null and u.get("row") != &"":
		return 2 if u.get("row") == &"many" else 1  # 봇 17: 속성 이름 표에 없는 패(낙뢰의 max_bolts 등)가 0점이 되지 않게
	var best := 0
	for md in (u.get("mods") if u.get("mods") != null else []):
		best = maxi(best, many_score(md) if many else mod_score(md))
	return best


static func mod_score(md: Resource) -> int:
	var prop := StringName(md.get("property"))
	var base := 1.0 if int(md.get("op")) == StatMod.Op.MUL else 0.0
	var up := float(md.get("value")) > base
	var down := float(md.get("value")) < base
	if (prop in HIT_PROPS or String(prop).contains("damage")) and up:
		return 2
	if prop in RATE_PROPS and down:
		return 2
	if prop in AREA_PROPS and up:
		return 1
	return 0


## 순수: '몇 번 더' 패 점수 (많이 2 · 넓게 1 · 그 밖 0). 늘리는 쪽일 때만.
static func many_score(md: Resource) -> int:
	var prop := StringName(md.get("property"))
	var base := 1.0 if int(md.get("op")) == StatMod.Op.MUL else 0.0
	if float(md.get("value")) <= base:
		return 0
	if prop in COUNT_PROPS:
		return 2
	if prop in AREA_PROPS:
		return 1
	return 0
