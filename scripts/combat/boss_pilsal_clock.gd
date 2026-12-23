class_name BossPilsalClock
extends RefCounted
## 필살 시계 (BossFrameData.pilsal_lines·pilsal_repeat·pilsal_frenzy_line, 순수 로직): 체력 비율이 줄을 처음 넘으면 필살 하나를 걸어 두고(pending),
## 마지막 줄을 넘은 뒤로는 repeat초마다 또 건다. 한 번에 여러 줄을 넘어도 걸린 필살은 하나 (겹치지 않게).
## 광폭 (enter_frenzy, frenzy_line > 0): 남은 줄·되풀이는 버리고 frenzy_line 아래에서 한 번, 그 뒤 frenzy_repeat초마다 (0 이하 = 한 번만).
## 12-23 사용자 "필살 늘려": 걸어 둔 필살은 광폭이 와도 사라지지 않는다 (광폭 전 몫은 광폭 안에서라도 나온다).
## 필살이 끝나면 (rest) min_gap초는 다음 것을 열지 않는다 — 걸린 것은 그대로 기다린다 (ready).
## BossBigBeat가 tick하고, ready면 열고 take, 시작 전에 접히면 give_back, 끝나면 rest.


var lines: PackedFloat32Array
## 외침 뒤 걸려 있던 필살이 기다리는 몫 (min_gap × 이 값, BossFrameData.pilsal_frenzy_hold).
var frenzy_hold: float = 0.4
## take한 필살이 아직 끝나지 않았나 (give_back이 그것만 되돌린다).
var _taken := false
var repeat: float = 0.0
## 광폭 중 절정 줄 (0 이하 = 광폭에도 줄·되풀이 그대로).
var frenzy_line: float = -1.0
## 광폭 절정 뒤 되풀이 (초, 0 이하 = 없음) · 필살 끝과 다음 필살 사이 (초).
var frenzy_repeat: float = 0.0
var min_gap: float = 0.0
## 다음 필살을 열 수 있을 때까지 (초).
var gap_left: float = 0.0
## 걸린 필살이 있나.
var pending: bool = false
## 걸린 것 뒤에 더 밀린 줄 필살 수.
var owed: int = 0
## 넘은 줄 수.
var crossed: int = 0
## 다음 되풀이까지 (초, 마지막 줄 전에는 INF).
var repeat_left: float = INF
## 광폭 절정 모드 (enter_frenzy 뒤), 절정을 이미 걸었나.
var in_frenzy: bool = false
var climax_done: bool = false
## 외침이 끝났을 때 이미 절정 줄 아래였으면 그때 친 수 (12-23 메인: 건너뛰지 않고 평소 공격 하나 뒤 한 번, 평소 절정과 같은 종류로).
var _low_from: int = -1
var _above: bool = false
## 마지막으로 연 필살이 광폭 절정인가 (give_back이 본다).
var _took_climax: bool = false


func _init(p_lines: PackedFloat32Array = PackedFloat32Array(), p_repeat: float = 0.0, p_frenzy_line: float = -1.0) -> void:
	lines = p_lines
	repeat = p_repeat
	frenzy_line = p_frenzy_line


## 체력 비율 hp_frac, 지난 시간 delta. hits = 광폭 뒤 평소 공격을 친 수 (-1 = 안 셈: 줄 아래에서 켜진 절정은 안 걸림).
func tick(hp_frac: float, delta: float, hits: int = -1) -> void:
	gap_left = maxf(gap_left - delta, 0.0)
	if in_frenzy:
		if climax_done and repeat_left < INF:
			repeat_left -= delta
			if repeat_left <= 0.0:
				pending = true
				repeat_left += frenzy_repeat
		if hp_frac > frenzy_line:
			_above = true  # 광폭 뽑기(FrenzyRoll)가 문턱 아래에서 켜도 채운 뒤에야 (켜자마자 절정이 아니게)
		elif _above and not climax_done:
			_climax()
		elif not climax_done and hits >= 0:
			if _low_from < 0:
				_low_from = hits
			elif hits > _low_from:
				_climax()
		return
	if repeat_left < INF:
		repeat_left -= delta
		if repeat_left <= 0.0:
			pending = true
			repeat_left += repeat
	while crossed < lines.size() and hp_frac <= lines[crossed]:
		crossed += 1
		if pending:
			owed += 1  # 앞 줄 것이 아직 걸린 채 다음 줄을 넘음: 겹치지 않고 그 뒤에 하나 더 (줄마다 하나, 사라지지 않게)
		pending = true
		if crossed == lines.size() and repeat > 0.0:
			repeat_left = repeat


func _climax() -> void:
	climax_done = true
	if pending:
		owed += 1  # 광폭 전 줄 것이 아직 걸려 있으면 (늦게 열리는 대장: 갈다합의 조용해지기 기다림) 절정이 그것에 묻히지 않게 뒤에 하나 더
	pending = true
	if frenzy_repeat > 0.0:
		repeat_left = frenzy_repeat


## 걸린 필살을 지금 열어도 되나 (앞 필살이 끝난 지 min_gap초가 지남).
func ready() -> bool:
	return pending and gap_left <= 0.0


## 필살이 끝났다 (BossBigBeat._finish): min_gap초 쉰다.
func rest() -> void:
	_taken = false
	gap_left = min_gap


## 광폭이 켜졌다 (BossBigBeat.tick): frenzy_line이 있으면 절정 모드로 — 남은 줄·되풀이를 버린다 (걸린 필살은 그대로 둔다).
func enter_frenzy() -> void:
	if frenzy_line <= 0.0 or in_frenzy:
		return
	in_frenzy = true
	gap_left = maxf(gap_left, min_gap * frenzy_hold)  # 외침 뒤 곧장 필살로 광폭을 먹지 않게: 걸려 있던 것은 조금 뒤에
	crossed = lines.size()
	repeat_left = INF


## 걸린 필살을 시작한다 (BossBigBeat._arm).
func take() -> void:
	pending = owed > 0
	owed = maxi(owed - 1, 0)
	_taken = true
	_took_climax = in_frenzy


## 연 필살이 시작 전에 접혔다 (BossBigBeat._abort): 다시 건다 (광폭 전에 연 것이 광폭 안에서 접혀도 — 걸어 둔 필살은 사라지지 않는다).
func give_back() -> void:
	if _taken and pending:  # 가져간 뒤에도 하나가 걸려 있었다 (owed에서 올라온 것): 되돌리는 것이 그것에 묻히지 않게
		owed += 1
	_taken = false
	pending = true
