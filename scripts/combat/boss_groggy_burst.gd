class_name BossGroggyBurst
extends RefCounted
## 그로기 끝 밀쳐내기 (GroggyBurstData): 틀 우두머리의 그로기가 끝나면 (BossFrame.end_break) 표를 달고,
## 매 틱 (BossFrame.tick) 걸 틈이 나면 터뜨림 공격을 다음 공격 자리에 끼워 바로 예고한다 — 버티기 털기와 같은 문
## (Brace.punish_now: 같은 공격 연속 금지·큰 박자 잠금·친 뒤 원래 공격으로 되돌림을 그대로 쓴다).
## start_window초 안에 틈이 안 나면 (영웅이 내닫는 중·우두머리 기절 등) 이번엔 접는다. 휘청(그로기 아닌 무력화) 끝엔 없음.

## 그로기가 끝난 판 시각 (걸기를 기다림).
const PENDING := &"groggy_burst_pending"
## 터뜨린 수 (시험·시뮬 기록).
const COUNT := &"groggy_bursts"


## 그로기가 끝났다 (BossFrame.end_break, GROGGY 표를 지우기 전).
static func on_groggy_end(e: Enemy, d: GroggyBurstData = null) -> void:
	if d == null:
		d = GroggyBurstData.get_default()
	if d.enabled and d.attack and e and e.attack:
		e.set_meta(PENDING, EnemyAttack.now_sec())


## 매 틱 (BossFrame.tick): 기다리는 중이면 걸어 본다.
static func tick(e: Enemy, f: BossFrameData, d: GroggyBurstData = null) -> void:
	if not e.has_meta(PENDING):
		return
	if d == null:
		d = GroggyBurstData.get_default()
	if not d.enabled or d.attack == null or expired(float(e.get_meta(PENDING)), EnemyAttack.now_sec(), d.start_window):
		e.remove_meta(PENDING)
		return
	if e.health == null or e.health.is_dead() or BossBreak.broken(e):
		return
	if Brace.punish_now(e, f, d.attack):
		e.remove_meta(PENDING)
		e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)


## 순수 로직: 그로기가 since에 끝났고 지금 now면 기다림이 끝났나.
static func expired(since: float, now: float, window: float) -> bool:
	return now - since > window
