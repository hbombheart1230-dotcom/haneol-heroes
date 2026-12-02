class_name FormTally
extends RefCounted
## 탐침 (probe/form-tally만, 합치지 않음 — 사용자 시험판 12 '만주에서 대형이 다 안 나와'): 물결마다 대형 데이터 수·차례에서 나온 수·
## 실제 세운 대형·자리에 선 구성원·물결이 끝날 때 차례에 남은 대형. 물결이 바뀔 때 [form-tally] 한 줄.

static var wave := -1
static var data := 0
static var popped := 0
static var brains := 0
static var placed := 0
static var skipped := 0
static var joined := 0
static var stage := ""


static func start_wave(i: int, n_forms: int, left_in_queue: int) -> void:
	if wave >= 0:
		print("[form-tally] %s w%d: data %d, popped %d, brains %d, members placed %d skipped %d joined %d, left in queue at end %d" % [
			stage, wave + 1, data, popped, brains, placed, skipped, joined, left_in_queue])
	wave = i
	stage = OS.get_environment("HH_AP_STAGE")
	data = n_forms
	popped = 0
	brains = 0
	placed = 0
	skipped = 0
	joined = 0
