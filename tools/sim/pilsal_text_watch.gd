extends "res://tools/sim/pilsal_accident.gd"
## 필살 답 글이 화면에 실제로 몇 초 떠 있었나 (메인 12-23: 시마즈 안내 글이 필살 이름에 지워져 한 번도 안 보임).
## pilsal_accident와 같은 판·같은 손·같은 env. 필살이 걸린 때부터 끝난 뒤 2초까지 BigBeatCueView가 그리는 글을 틀마다 적는다.
## 줄: [text] stage hero hand try 글 | 뜬 때 (걸린 뒤 초) | 가장 길게 이어진 초  · [text-low] = 1초 아래.
## 같은 자리(위 띠)의 다른 층(배움 글·카드 글)에 가리는 것은 못 본다 → 영상으로.

const AFTER := 120  # 끝난 뒤 더 보는 틀

var _boss: Enemy
var _t := 0.0  # 필살이 걸린 뒤 진짜 초
var _now := ""
var _from := 0.0
var _runs: Array = []  # [글, 뜬 때, 이어진 초]
var _try := 0


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	_boss = e
	_t = 0.0
	_now = ""
	_runs = []
	var r: Dictionary = await super(main, e, p, c, hand)
	if r.is_empty():
		return r
	for i in AFTER:
		if not is_instance_valid(p):
			break
		p.set_move_input(Vector2.ZERO)
		p.health.current = p.health.max
		await _frame(true)
	_cut()
	_try += 1
	for x: Array in _runs:
		print("[%s] %s hand %s try %d ok %s 글 '%s' | %.2f | %.2f" % ["text-low" if float(x[2]) < 1.0 else "text", e.data.id if is_instance_valid(e) else &"?", hand, _try, r["ok"], x[0], x[1], x[2]])
	return r


func _frame(armed: bool) -> void:
	await process_frame
	if not armed:
		return
	_t += 1.0 / 60.0  # 고정 60틀: 타격 멈춤 중에도 진짜 시간은 한 틀에 1/60초 (배율로 나누면 부풂)
	var w := _word()
	if w != _now:
		_cut()
		_now = w
		_from = _t


func _cut() -> void:
	if _now != "":
		_runs.append([_now, _from, _t - _from])
	_now = ""


## 지금 그려지는 큰 글 (BigBeatCueView._draw와 같은 차례).
func _word() -> String:
	if not is_instance_valid(_boss):
		return ""
	var v := BigBeatCueView.of(_boss)
	if v == null or v.is_queued_for_deletion():
		return ""
	if v.stagger_word != "":
		return v.stagger_word
	if v._done > 0.0:
		return "피했다" if v.done_dodge else "기세를 꺾었다!"
	return v.label
