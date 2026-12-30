class_name FormationAim
extends RefCounted
## 대형의 겨눔 시작 (FormationBrain에서 나눔, 동작 같음): 모두 함께·무리 차례·북 첫 박.


## 같은 순간 모두 겨눔 시작. 못 겨누는 사람(회복·기절·경직·넘어짐)이 있으면 b.data.aim_gather까지 기다려 다 같이,
## 그 뒤엔 준비된 사람만. 아무도 못 겨누면 AIM에 남아 다시 (b.data.aim_retry까지) — 겨눔 없이 장전으로 넘어가지 않게.
static func all(b: FormationBrain, player: Player) -> void:
	b._aiming = []
	if player == null or player.is_dead():
		b.cycle.aim_done()
		return
	if b.walk.wants(b, player):  # 겨누려는 사이 절반 넘게 화면 밖이 됐다: 멈춤 단계로 돌아가 마저 걸어 들어온다 (12-29)
		b.cycle.halt_again()
		return
	var al := b.alive()
	var able := al.filter(func(e: Enemy) -> bool: return b.why_not(e) == "")
	if able.is_empty():
		if b._aim_wait >= b.data.aim_retry:  # 끝내 아무도 못 겨눴다: 이번 주기는 넘긴다
			b.cycle.aim_done()
		return
	if able.size() < al.size() and b._aim_wait < b.data.aim_gather:
		return  # 남은 사람이 준비되기를 조금 기다린다
	var now := b.volley.split(b.data, able)  # 무리 차례면 앞 무리만 지금, 나머지는 늦춰 둔다 (FormationVolley)
	while true:
		for e: Enemy in now:
			if is_instance_valid(e) and e.attack.begin_windup(e.global_position, player):
				LateStop.settle(e)  # 지옥에서 늦게 치는 정예: 바닥·멎음이 보이게 (여긴 on_windup을 안 지난다)
				b._aiming.append(e)
		if not b._aiming.is_empty() or not b.volley.pending():
			break
		now = b.volley.next_group()  # 앞 무리가 아무도 못 쏨 (가림·화면 밖): 다음 무리가 바로
	if b._aiming.is_empty():
		b.volley.clear()
		if b._aim_wait >= b.data.aim_retry:  # 끝내 아무도 못 겨눔 (모두 가림): 이번 주기는 넘긴다 — 겨눔에 갇혀 움직이지 않던 것 (검토 12-08)
			b.cycle.aim_done()
		return
	b.aimed_at = EnemyAttack.now_sec()
	EnemyActions.play_windup((MetaRef.valid(b._aiming[0]) as Enemy).attack)  # 예고 소리는 한 번 (여럿이 겹치지 않게)
	_group_sfx(b)
	b.aimed.emit(b._aiming)


## 북 첫 박: 겨눌 수 있는 사람 모두 같은 순간 (무리 차례 없이). 아무도 못 겨누면 false (제 차례를 이어 간다).
static func together(b: FormationBrain, player: Player) -> bool:
	if player == null or player.is_dead() or b.walk.wants(b, player):
		return false
	for e: Enemy in b.alive():
		if b.why_not(e) == "" and e.attack.begin_windup(e.global_position, player):
			LateStop.settle(e)
			b._aiming.append(e)
	if b._aiming.is_empty():
		return false
	b.together = true
	b.cycle.aim_now()
	b.aimed_at = EnemyAttack.now_sec()
	EnemyActions.play_windup((MetaRef.valid(b._aiming[0]) as Enemy).attack)
	b.aimed.emit(b._aiming)
	return true


## 늦춘 무리 차례: 아직 겨눌 수 있는 사람만 겨눔 시작 (예고 소리·무리 소리 한 번).
static func late(b: FormationBrain, list: Array, player: Player) -> void:
	if player == null or player.is_dead():
		b.volley.clear()
		return
	var started: Array = []
	for e: Enemy in list:
		if e.formation == b and not e.health.is_dead() and b.why_not(e) == "" and e.attack.begin_windup(e.global_position, player):
			LateStop.settle(e)
			started.append(e)
	if started.is_empty():
		return
	b._aiming.append_array(started)
	b.aimed_at = EnemyAttack.now_sec()  # 다른 대형은 이 무리 겨눔에서도 volley_gap을 띄운다
	EnemyActions.play_windup((MetaRef.valid(started[0]) as Enemy).attack)  # 방금 겨눈 적 (begin_windup 통과)
	_group_sfx(b)
	b.aimed.emit(started)


static func _group_sfx(b: FormationBrain) -> void:
	if b.data.group_sfx != &"" and Feedback.instance and not b.drum.mutes():
		Feedback.instance.play(b.data.group_sfx, 0.0)
