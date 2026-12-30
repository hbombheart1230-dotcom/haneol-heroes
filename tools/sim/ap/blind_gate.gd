extends "res://tools/sim/ap/pair_run.gd"
## 봇 관문 (12-26): 숨은 값만 흔든 판의 입력이 안 흔든 판과 끝까지 같은가 (tests/bot_blind.gd). 새 봇 판은 이것을 지나야 표준이 된다.
## env는 pair_run과 같다. HH_PAIR_ARMS = 견줄 것 (기본 trace.again.swap.slam.late.next.off.arrow.size.body), HH_PAIR_HAND = 재는 판 번호. trace가 바탕, again은 같은 씨앗이 같은 판인지.
## 갈린 까닭 둘: "봇"은 세계가 같은데 입력이 달라진 것 = 샌 것. "관문"은 입력보다 세계가 먼저 달라진 것 = 관문의 흠 (통과도 샘도 아니다).
## swap = 봇에게 안 보이고 예고의 값을 바꿨다 되돌리기만 한 판: 세계까지 trace와 같아야 한다.
## body = 화면 밖 적을 진짜로 옮긴 판: 입력이 먼저 갈리면 샌 것, 세계가 먼저 갈리면 옮긴 탓이라 '거기까지 안 샘' (흠이 아니다). 마지막에 본 틀 수를 적는다.
## 줄: "[blind] <갈래> <칸> seed N: 같음 줄 M" 또는 "… 갈림 n번째 줄 (t초)" + 두 줄. 하나라도 갈리면 1로 끝난다 (빨강).

const WAYS := ["trace", "again", "slam", "late", "next", "off", "arrow", "size", "all", "swap", "body"]

var _files := {}  # [칸, 씨앗] → {갈래: 파일}
var _looked := [0, 0]  # body가 샘을 볼 수 있던 틀, 전체 틀
var _split := {}  # 갈래 → [견준 판, 봇이 샌 판, 관문의 흠]


func _initialize() -> void:
	if OS.get_environment("HH_PAIR_ARMS") == "":
		OS.set_environment("HH_PAIR_ARMS", "trace.again.swap.slam.late.next.off.arrow.size.body")
	super()


func _known(arm: String) -> bool:
	return WAYS.has(arm)


func _arm(arm: String, seed_no: int, cell: String) -> Dictionary:
	var f := OS.get_user_data_dir().path_join("blind_%s_%d_%s.txt" % [arm, seed_no, cell])
	(_files.get_or_add([cell, seed_no], {}) as Dictionary)[arm] = f
	return {"HH_BOT_BLIND": "trace" if arm == "again" else arm, "HH_BOT_BLIND_FILE": f}


func _done(x: Array) -> void:
	super(x)
	var got: Dictionary = _files[[x[4], x[2]]]
	got["_ok"] = (got.get("_ok", []) as Array) + [x[1]]
	if not (got["_ok"] as Array).has("trace"):
		return
	for arm: String in got["_ok"]:
		if arm != "trace" and not got.has("_" + arm):
			got["_" + arm] = true
			_compare(arm, x[4], x[2], got["trace"], got[arm])


func _compare(arm: String, cell: String, seed_no: int, one: String, two: String) -> void:
	var a := FileAccess.get_file_as_string(one).split("\n", false)
	var b := FileAccess.get_file_as_string(two).split("\n", false)
	var at := BotBlind.first_split(a, b)
	var n: Array = _split.get_or_add(arm, [0, 0, 0])
	n[0] += 1
	if arm == "body":
		var till := BotBlind.first_world(a, b)
		_looked[0] += a.size() if till < 0 else till
		_looked[1] += a.size()
	if at < 0 and BotBlind.first_world(a, b) < 0 and not a.is_empty():
		print("[blind] %s %s seed %d: 같음 줄 %d" % [arm, cell, seed_no, a.size()])
		return
	var w := BotBlind.first_world(a, b)
	var mine := at >= 0 and (w < 0 or w > at)
	at = at if at >= 0 else w  # 입력은 같은데 세계만 갈렸다: 관문의 흠
	n[1 if mine else 2] += 1
	if arm == "body" and not mine:
		print("[blind] body %s seed %d: 옮긴 탓에 %d번째 줄 (%.1f초)에서 세계가 갈림, 거기까지 안 샘 (전체 %d줄)" % [cell, seed_no, w, w / 60.0, a.size()])
		return
	_bad += 1
	print("[blind] %s %s seed %d: 갈림(%s) %d번째 줄 (%.1f초)" % [arm, cell, seed_no, "봇" if mine else "관문", at, at / 60.0])
	for i in [at - 1, at]:
		print("[blind-a] %s" % (a[i] if i >= 0 and i < a.size() else "-"))
		print("[blind-b] %s" % (b[i] if i >= 0 and i < b.size() else "-"))


func _finish() -> void:
	for arm: String in _split:
		print("[blind-sum] %s 봇이 샌 판 %d/%d, 관문의 흠 %d" % [arm, _split[arm][1], _split[arm][0], _split[arm][2]])
	if _looked[1] > 0:
		print("[blind-sum] body 샘을 본 틀 %d/%d" % _looked)
