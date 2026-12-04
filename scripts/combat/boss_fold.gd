class_name BossFold
extends RefCounted
## 그림 폭 접기 (BossMarkData.pull_to_line, 묵포도도 큰 다람쥐 제어): 띠가 칠 때 띠 안 영웅을 띠의 가운데 선으로 끌어온다.
## 1장 개구리 혀(보스 쪽 한 줄 당기기)와 달리 띠 전체를 접힌 선으로 모으는 넓은 당기기. 버팀(CcGuard)·내닫기 회피는 지금 제어 규칙 그대로.


## 띠 안 영웅을 가운데 선 쪽으로 (최대 pull_to_line px). 끌었으면 true.
static func pull(m: BossMark) -> bool:
	var p := m.player
	if p == null or not is_instance_valid(p) or p.is_dead() or p.is_dashing():
		return false
	if m.data.shape != BossMarkData.Shape.BAND or not m.contains(p.global_position):
		return false
	var across := m.dir.orthogonal()  # 띠의 폭 방향 (dir은 띠의 긴 쪽)
	var off := (p.global_position - m.global_position).dot(across)
	var move := -signf(off) * minf(absf(off), m.data.pull_to_line)
	if absf(move) < 1.0:
		return false
	return p.apply_control(m.source if is_instance_valid(m.source) else null, across * move, m.data.fold_time)


## 시험용: 띠 안 자리 pos가 접히면 갈 곳 (끌기 상한까지).
static func folded_to(m: BossMark, pos: Vector2) -> Vector2:
	var across := m.dir.orthogonal()
	var off := (pos - m.global_position).dot(across)
	return pos - across * signf(off) * minf(absf(off), m.data.pull_to_line)
