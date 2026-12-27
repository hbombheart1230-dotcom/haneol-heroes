class_name SkillRun
extends RefCounted
## 발동된 기술의 진행 상태. 여러 프레임에 걸치는 기술(연타 등)은 상속해 tick을 구현한다.

var finished: bool = false
var hits: int = 0
## 기술 한 번 = 멈칫 한 번 (CastFreeze): 이 진행의 표 (0 = 없음).
var freeze_token: int = 0
## 0 이상이면 누르는 순간 이 맞힐 수로 발동을 알린다 (휘감는 기술: 소리·흔들림이 붓보다 늦지 않게).
## 끝날 때 다시 알리지 않는다.
var announce_hits: int = -1
## true가 되면 SkillRuns가 다음 틱에 그때까지 맞힌 수로 한 번 알린다 (끝이 늦게 오는 기술: 성좌진 남는 별자리).
var announce_early: bool = false
## 그만둬서 끝났으면 true: 끝나도 발동 알림(skill_cast)을 내지 않는다 (쓰러짐·구역 넘기 뒤 점수·소리 없게).
var cancelled: bool = false


static func instant(p_hits: int) -> SkillRun:
	var r := SkillRun.new()
	r.hits = p_hits
	r.finished = true
	return r


## 남은 진행을 그만둔다 (구역 넘기: 늦게 떨어지는 것이 새 구역에서 치지 않게). 그만뒀으면 true.
## 기본은 그만둔다 (32: 유성·물길·화폭의 남은 타가 착지 뒤 다시 나오고 거짓 발동 알림을 냈다). 더 치울 것이 있는 기술만 덮어쓴다 (성좌진·칼바람).
func cancel() -> bool:
	if finished:
		return false
	finished = true
	cancelled = true
	return true


## 아직 아무 일도 일어나지 않았는지 (맞힘 수가 아니라: 빈 곳에 놓은 별·끌어온 천둥도 나간 것이다). 참이면 그만둘 때 쿨타임을 돌려준다.
## 기본은 거짓 — 나가기 전 기다리는 기술만 덮어쓴다 (광개토 땅울림 착지 전, 18.2 보고).
func unfired() -> bool:
	return false


## 반환: 끝났으면 true.
func tick(_delta: float) -> bool:
	return finished
