class_name RunRecords
extends RefCounted
## 깬 시간·쓰러진 횟수를 치하하는 기록 (사용자 12-08 "오키", 서버 없이 폰 안에만 — GameSettings.run_records로 저장):
##  가) 오락실 이니셜: 전장 × 난이도마다 으뜸 다섯 (깬 시간 짧은 순). 다섯 안에 들면 결과 화면에서 이니셜 3자를 새긴다
##      (InitialsCarve). 들 때는 마지막 이니셜로 먼저 넣어 두고, 새기면 바꾼다 (새기지 않고 나가도 기록은 남음).
##  나) 개인 기록: 영웅 × 전장 × 난이도의 가장 빠른 시간과 표시 — 첫 도전에 이김(nofall: 그 전장·난이도를 처음 이긴 판이
##      한 번도 안 지고 이김 — 판 안 되살아남이 없어 '쓰러짐' = 이기기 전 진 판 수, DefeatLesson 연패, 메인 12-08 동의),
##      한 대도 안 맞음(nohit: HitLog.total = 0). 화면 글은 쉬운 말 ("첫 도전에 이김", "한 대도 안 맞음").
## 시뮬·봇은 기록하지 않는다 (recording = false, tests/sim_build.gd). 판 밖 성장 없음 — 보기만 (전장 고르기·결과 화면).
## 저장 꼴: {"board": {"전장/단계": [{"i": "ABC", "t": 초, "h": 영웅, "f": 쓰러짐, "x": 맞음}, …]},
##          "best": {"영웅/전장/단계": {"t": 초, "nofall": bool, "nohit": bool}}, "initials": "ABC"}.

const TOP := 5
## 이름 새기기 글자 (12-24: 영문 대신 초성). 열아홉 닿소리, 막는 목록 없음 (사용자: 욕처럼 읽혀도 재미). 영어 화면은 예전 영문 그대로.
const LETTERS_KO := "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
const LETTERS_LATIN := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

## 시뮬·봇 판이면 false (기록 안 함).
static var recording := true


static func _root() -> Dictionary:
	var r: Dictionary = GameSettings.run_records
	for k in ["board", "best"]:
		if not (r.get(k) is Dictionary):
			r[k] = {}
	return r


static func board_key(stage_id: StringName, level: int) -> String:
	return "%s/%d" % [stage_id, level]


static func best_key(hero_id: StringName, stage_id: StringName, level: int) -> String:
	return "%s/%s/%d" % [hero_id, stage_id, level]


## 으뜸 다섯 (사본, 빠른 순).
static func board(stage_id: StringName, level: int) -> Array:
	return (_root()["board"].get(board_key(stage_id, level), []) as Array).duplicate(true)


## 순수 로직: t초가 이 목록에서 몇 위에 드나 (0부터, 다섯 밖이면 -1). 같은 시간은 먼저 세운 기록이 앞.
static func rank_in(list: Array, t: float) -> int:
	for i in list.size():
		if t < float(list[i].get("t", INF)):
			return i if i < TOP else -1
	return list.size() if list.size() < TOP else -1


## 순수 로직: 목록에 넣고 다섯까지 자른 새 목록.
static func inserted(list: Array, entry: Dictionary, at: int) -> Array:
	var out := list.duplicate(true)
	out.insert(at, entry)
	out.resize(mini(out.size(), TOP))
	return out


## 지금 화면 말에 맞는 글자 줄 (영어면 영문, 아니면 초성).
static func alphabet() -> String:
	return LETTERS_LATIN if Loc.english else LETTERS_KO


## 처음 이름 (기록이 없거나 깨졌을 때): 첫 글자 세 개.
static func default_initials() -> String:
	return alphabet()[0].repeat(3)


## 마지막으로 새긴 이니셜 (없으면 첫 글자 세 개).
static func last_initials() -> String:
	var v: Variant = _root().get("initials", "")
	var s: String = v if v is String else ""  # 저장에 숫자 등이 있으면 String(v)가 오류
	return s if valid_initials(s) else default_initials()


static func valid_initials(s: String) -> bool:
	if s.length() != 3:
		return false
	for ch in s:
		if not (LETTERS_KO.contains(ch) or LETTERS_LATIN.contains(ch)):  # 예전 영문 이름도 그대로 읽힌다
			return false
	return true


## 이긴 판 기록 (저장은 부른 쪽). falls = 이 판 전 이 전장·난이도에서 진 판 수, hits = 이 판에 맞은 수.
## 돌려줌: {"rank": 으뜸 다섯 자리(-1 = 밖), "new_best": 개인 가장 빠름 갱신, "nofall", "nohit", "t", "f", "x"}.
static func submit(hero_id: StringName, stage_id: StringName, level: int, t: float, falls: int, hits: int) -> Dictionary:
	var first := best(hero_id, stage_id, level).is_empty()  # 이 전장·난이도를 처음 이긴 판
	var out := {"rank": -1, "new_best": false, "nofall": first and falls <= 0, "nohit": hits <= 0, "t": t, "f": falls, "x": hits}
	if not recording or t <= 0.0 or stage_id == &"":
		return out
	var root := _root()
	var bk := board_key(stage_id, level)
	var list: Array = root["board"].get(bk, [])
	var rank := rank_in(list, t)
	if rank >= 0:
		root["board"][bk] = inserted(list, {"i": last_initials(), "t": t, "h": String(hero_id), "f": falls, "x": hits}, rank)
	out["rank"] = rank
	var pk := best_key(hero_id, stage_id, level)
	var mine: Dictionary = root["best"].get(pk, {})
	var best := float(mine.get("t", 0.0))
	out["new_best"] = best <= 0.0 or t < best
	root["best"][pk] = {"t": t if bool(out["new_best"]) else best,
		"nofall": bool(mine.get("nofall", false)) or bool(out["nofall"]), "nohit": bool(mine.get("nohit", false)) or hits <= 0}
	return out


## 이니셜 새기기: 그 전장·단계 rank 자리의 이니셜을 바꾸고 마지막 이니셜로 기억 (저장은 부른 쪽).
static func carve(stage_id: StringName, level: int, rank: int, initials: String) -> bool:
	if not valid_initials(initials):
		return false
	var root := _root()
	var list: Array = root["board"].get(board_key(stage_id, level), [])
	if rank < 0 or rank >= list.size():
		return false
	root["initials"] = initials
	list[rank]["i"] = initials
	return true


## 으뜸 다섯 그 자리에 칭호 이름을 붙인다 ("n" 칸, 옛 기록엔 없음 = 칭호 없음). 저장은 부른 쪽.
static func tag_entry(stage_id: StringName, level: int, rank: int, title: String) -> void:
	var list: Array = _root()["board"].get(board_key(stage_id, level), [])
	if rank >= 0 and rank < list.size():
		list[rank]["n"] = title


## 개인 기록 ({} = 아직 못 깸).
static func best(hero_id: StringName, stage_id: StringName, level: int) -> Dictionary:
	return (_root()["best"].get(best_key(hero_id, stage_id, level), {}) as Dictionary).duplicate()


## "3:52" 꼴.
static func clock(t: float) -> String:
	return "%d:%02d" % [floori(t / 60.0), floori(t) % 60]
