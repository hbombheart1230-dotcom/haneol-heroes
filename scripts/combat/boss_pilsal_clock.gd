class_name BossPilsalClock
extends RefCounted
## 필살 시계 (BossFrameData.pilsal_lines·pilsal_repeat·pilsal_frenzy_line, 순수 로직): 체력 비율이 줄을 처음 넘으면 필살 하나를 걸어 두고(pending),
## 마지막 줄을 넘은 뒤로는 repeat초마다 또 건다. 한 번에 여러 줄을 넘어도 걸린 필살은 하나 (겹치지 않게).
## 광폭 (enter_frenzy, frenzy_line > 0): 남은 줄·되풀이·걸린 필살을 버리고 frenzy_line 아래에서 한 번만 (12-22 광폭 끝 절정).
## BossBigBeat가 tick하고, 필살을 열면 take, 시작 전에 접히면 give_back (광폭 전에 연 것이 광폭 안에서 접히면 버린다).

var lines: PackedFloat32Array
var repeat: float = 0.0
## 광폭 중 절정 줄 (0 이하 = 광폭에도 줄·되풀이 그대로).
var frenzy_line: float = -1.0
## 걸린 필살이 있나.
var pending: bool = false
## 넘은 줄 수.
var crossed: int = 0
## 다음 되풀이까지 (초, 마지막 줄 전에는 INF).
var repeat_left: float = INF
## 광폭 절정 모드 (enter_frenzy 뒤), 절정을 이미 걸었나.
var in_frenzy: bool = false
var climax_done: bool = false
## 외침이 끝났을 때 이미 절정 줄 아래였나 (12-23 메인: 건너뛰지 않고 평소 공격 하나 뒤 한 번, 답이 있는 큰 필살로).
var low_climax: bool = false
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
	if in_frenzy:
		if hp_frac > frenzy_line:
			_above = true  # 광폭 뽑기(FrenzyRoll)가 문턱 아래에서 켜도 채운 뒤에야 (켜자마자 절정이 아니게)
		elif _above and not climax_done:
			climax_done = true
			pending = true
		elif not climax_done and hits >= 0:
			if _low_from < 0:
				_low_from = hits
			elif hits > _low_from:
				climax_done = true
				low_climax = true
				pending = true
		return
	if repeat_left < INF:
		repeat_left -= delta
		if repeat_left <= 0.0:
			pending = true
			repeat_left += repeat
	while crossed < lines.size() and hp_frac <= lines[crossed]:
		crossed += 1
		pending = true
		if crossed == lines.size() and repeat > 0.0:
			repeat_left = repeat


## 광폭이 켜졌다 (BossBigBeat.tick): frenzy_line이 있으면 절정 모드로 — 남은 줄·되풀이·아직 시작 안 한 필살을 버린다.
func enter_frenzy() -> void:
	if frenzy_line <= 0.0 or in_frenzy:
		return
	in_frenzy = true
	pending = false
	crossed = lines.size()
	repeat_left = INF


## 걸린 필살을 시작한다 (BossBigBeat._arm).
func take() -> void:
	pending = false
	_took_climax = in_frenzy


## 연 필살이 시작 전에 접혔다 (BossBigBeat._abort): 다시 건다. 광폭 전에 연 것이 광폭 안에서 접혔으면 버린다 —
## 광폭에서는 끝 무렵 절정 한 번뿐 (외침 뒤 곧 한 번 + 15%에 또 한 번이 되지 않게, test/23 Codex 중간 1).
func give_back() -> void:
	if in_frenzy and not _took_climax:
		return
	pending = true
