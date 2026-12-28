class_name HitRecordMore
extends RefCounted
## 놀이 기록의 흐름 줄 (12-28 메인: 사용자가 폴드에서 기록을 자주 보내 준다). 맞은 기록과 같은 파일·같은 칸, row 칸으로 가른다. HitRecordLog가 붙인다.
## 읽기만 한다 (게임 동작 같음). 화면 있는 시험판에서만 (출시판·시뮬에서는 노드도 신호도 없음). 개인정보 없음.
## wave 칸은 셋 다 비우고 물결은 tag에 적는다: 읽는 도구가 wave 칸의 첫 줄~끝 줄로 물결 길이를 재기 때문.
##  - row=vital: VITAL_S초마다. note = hp=지금/최대|foes=산 적 수|boss=이름:남은 비율+… (대장·중장이 없으면 boss 없음).
##  - row=dealt: 물결이 끝날 때 등급마다 한 줄. rank = grunt 떼·elite 정예와 중장·boss 대장·prop 필살 답 물체 (체력을 되채우며 타 수로 세는 것도 있어
##    떼와 따로), dmg = 깎은 합 (대장이 광폭 문턱에 닿는 한 방은 넘친 몫까지), wind = 그 물결 초,
##    kind = done 끝남 / part 도중에 저장함, note = 기술:피해|… 많은 것부터 (basic 기본 공격·dash 내닫기 타·card 패의 덤 타·
##    fling 날아간 몸·ally 부른 동료·other 불과 장치 등).
##  - row=end: 파일마다 맨 끝 한 줄. kind = win 이김 / lose 쓰러짐 / quit 그만둠 / open 아직 하는 중에 저장 (앱을 밀어 끄면 이것으로 남는다).
##    dmg·cause·enemy·rank = 마지막에 맞은 것, note = 그때의 초(last_t)·끝난 물결·hp·처치 수.

const VITAL_S := 5.0
const RANKS := ["grunt", "elite", "boss", "prop"]

## 시험용: 화면이 없어도 켠다 (HitRecordLog.force와 따로 — 그것은 시뮬도 켠다).
static var force := false

## 판을 그만두고 나가는 중 (HitRecordLog가 장면이 빠질 때 넣는다).
var quit := false
var last_hit := {}
var _main: Node
var _seg := ""
var _seg_t := 0.0
var _next := VITAL_S
var _sum := {}  # 등급 → {기술: 피해}
var _seen := {}


static func enabled() -> bool:
	return HitRecordLog.enabled() and (force or DisplayServer.get_name() != "headless")


func _init(m: Node) -> void:
	_main = m
	DealtBy.on = true
	DealtBy.tag = &""


## 틱마다: 새 적을 듣고, 물결이 바뀌었으면 준 피해 줄, 때가 되면 체력 줄.
func poll(now: float, foes: Array) -> Array[Dictionary]:
	DealtBy.on = true  # 앞 판 장면이 늦게 빠지며 껐을 수 있다
	for o in foes:
		var e := o as Enemy
		if e and e.health and not _seen.has(e.get_instance_id()):
			_seen[e.get_instance_id()] = true
			e.health.damaged.connect(_on_dealt.bind(e))
	var out: Array[Dictionary] = []
	var s := segment(_main.spawner.waves if _main.spawner else null)
	if s != _seg:
		if _seg != "":  # 숨 고르기에 준 피해는 다음 물결에 든다
			out.append_array(flush(now))
		_seg = s
		_seg_t = now
	if now >= _next:
		_next = now + VITAL_S
		out.append(_vital())
	return out


## 지금 물결 이름: w1~·boss, 숨 고르기면 "".
static func segment(w: WaveRunner) -> String:
	if w == null:
		return ""
	match w.phase:
		WaveRunner.Phase.RUN:
			return "w%d" % (w.index + 1)
		WaveRunner.Phase.BOSS:
			return "boss"
	return ""


func _on_dealt(_en: Node, _t: int, _amount: int, _inc: int, _mult: float, applied: int, e: Enemy) -> void:
	if applied <= 0 or not is_instance_valid(e) or e.has_meta(BossFlag.NO_CREDIT):  # 처치 연출의 정리·적 화살은 준 피해가 아니다
		return
	add("prop" if e.is_in_group(BossPilsalAnswer.GROUP) else HitRecordDash.rank_of(e), DealtBy.who(), applied)


func add(rank: String, who: String, n: int) -> void:
	var by: Dictionary = _sum.get_or_add(rank, {})
	by[who] = int(by.get(who, 0)) + n


## 모은 피해를 줄로 내고 비운다.
func flush(now: float) -> Array[Dictionary]:
	var out := dealt_rows(now, "done")
	_sum.clear()
	return out


func dealt_rows(now: float, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rank: String in RANKS:
		var by: Dictionary = _sum.get(rank, {})
		if by.is_empty():
			continue
		var names := by.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b] or (by[a] == by[b] and a < b))
		var total := 0
		var parts: PackedStringArray = []
		for k: String in names:
			total += int(by[k])
			parts.append("%s:%d" % [k, by[k]])
		out.append({"row": "dealt", "t": now, "tag": _seg if _seg != "" else "-", "rank": rank, "dmg": total, "wind": now - _seg_t,
			"kind": kind, "note": "|".join(parts)})
	return out


func _hp() -> String:
	var p := MetaRef.valid(_main.player) as Player
	return "hp=%d/%d" % [p.health.current, p.health.max] if p and p.health else "hp=-"


func _vital() -> Dictionary:
	var note: PackedStringArray = [_hp(), "foes=%d" % (_main.spawner.alive_count() if _main.spawner else 0)]
	var bosses: PackedStringArray = []
	for n in _main.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := n as Enemy
		if e and e.data and e.health and e.health.is_alive():
			bosses.append("%s:%.2f" % [e.data.id, e.health.percent()])
	if not bosses.is_empty():
		note.append("boss=" + "+".join(bosses))
	return {"row": "vital", "tag": _seg if _seg != "" else "-", "note": "|".join(note)}


## 파일 끝에만 붙는 줄 (쓸 때마다 새로): 아직 안 끝난 물결의 준 피해와 판이 끝난 까닭.
func tail(now: float) -> Array[Dictionary]:
	var out := dealt_rows(now, "part")
	var st: GameState = _main.state
	var kind := "quit" if quit else "open"
	if st and not st.is_playing():
		kind = "win" if st.result == GameState.Result.VICTORY else "lose"
	var note: PackedStringArray = ["wave=%s" % (_seg if _seg != "" else "-"), _hp(), "kills=%d" % (st.kills if st else 0)]
	if not last_hit.is_empty():
		note.append("last_t=%.2f" % float(last_hit["t"]))
	var h := {"row": "end", "t": now, "kind": kind, "note": "|".join(note)}
	for k: String in ["dmg", "cause", "enemy", "rank"]:
		h[k] = last_hit.get(k, "")
	out.append(h)
	return out
