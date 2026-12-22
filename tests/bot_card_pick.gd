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
	&"radial_blades", &"finish_blades", &"counter_follow_ratio", &"recut_time", &"path_time", &"leave_path_time"]
const RATE_PROPS := [&"melee_interval", &"ranged_interval", &"full_charge_time", &"cooldown"]
const AREA_PROPS := [&"radius", &"width", &"length", &"cone_deg", &"cut_len_k"]

static func mode() -> String:
	var m := OS.get_environment("HH_BOT_CARDS")
	return m if m in ["damage", "random"] else "first"


## 고르기 한 번. r = 그 판의 사전 (판마다 새로 — 첫 고르기에서 셈을 0으로, [vs-cards] strategy 칸을 이 손으로).
static func pick(sc: SealChoice, r: Dictionary) -> void:
	if not r.has("_card_n"):
		r["_card_n"] = 0
		(r.get("_meta", {}) as Dictionary)["cards"] = mode()
	var i := choose(sc.choices, mode(), int(r["_card_n"]))
	r["_card_n"] = int(r["_card_n"]) + 1
	VsTally.note_cards(r, sc.choices, i)
	sc.pick(i)


static func choose(choices: Array, how: String, serial: int) -> int:
	if choices.is_empty():
		return 0
	if how == "random":
		return mini(int(BotRng.f(&"card", [serial]) * choices.size()), choices.size() - 1)
	if how != "damage":
		return 0
	var best := 0
	var best_s := -1
	for i in choices.size():
		var s := score(choices[i])
		if s > best_s:
			best = i
			best_s = s
	return best


static func score(u: Resource) -> int:
	var best := 0
	for md in (u.get("mods") if u.get("mods") != null else []):
		best = maxi(best, mod_score(md))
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
