class_name BotMarkOwner
extends RefCounted
## 셈만 (39): 바닥 표시(BossMark)를 어느 기술이 깔았나. 표시가 처음 보인 틱에 그 대장이 하던 공격의 이름을 적어 두었다가,
## 표시에 맞은 줄(BotWindow.hits)의 공격 이름 칸에 "mark:이름"으로 쓴다. 봇의 판단·난수는 읽지도 쓰지도 않는다.

static var _by := {}


## 처음 본 표시 (BossMoveTally._watch_marks). 예고 중이면 지금 공격, 아니면 방금 친 공격이 깐 것.
static func seen(m: BossMark, a: EnemyAttack) -> void:
	if _by.size() > 512:
		_by.clear()
	var d := a.data if a.state == EnemyAttack.State.WINDUP or a.last_struck == null else a.last_struck
	_by[m.get_instance_id()] = BotAttr.att_name(d)


## 지금 친 표시의 주인 ("mark:?" = 못 찾음).
static func name_of(m: BossMark) -> String:
	return "mark:" + (String(_by.get(m.get_instance_id(), "?")) if m else "?")
