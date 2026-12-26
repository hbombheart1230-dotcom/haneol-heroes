class_name BotHear
extends RefCounted
## 봇 23 귀 (12-26, astra 검토 6번, HH_BOT_HEAR=1): 정말로 난 예고 소리만 듣는다.
## 앞 봇은 공격 자료에 소리가 있으면 들은 것으로 쳤다. 게임은 같은 소리가 간격(정예·대장 0.06초, 떼 소리는 조금 더) 안에 또 나면 버린다 (FeedbackAudio.play).
## 게임이 소리를 부탁할 때 부르는 자리(FeedbackAudio.probe)에서 같은 간격 규칙을 판 시각으로 다시 센다 — 게임은 실제 시각으로 재서, 빨리 돌리는 재기에서는 재생기를 그대로 볼 수 없다.
## 난 소리 하나는 그때 시작한 예고 하나에만 붙는다 (소리에 자리가 없다). 목소리 수가 꽉 차 밀리는 것은 안 센다 (졸병 소리만 해당, 정예·대장은 밀리지 않는다).

const FRESH := 0.05  ## 예고가 시작된 틱과 봇이 보는 틱의 차이 (초)

static var ON: bool = BotVersion.ask("HH_BOT_HEAR") == "1"
static var c := {}
static var _last := {}  # 소리 → 마지막으로 난 때
static var _free := {}  # 소리 → 아직 주인이 없는, 난 때들
static var _met := {}  # 공격 → [예고 번호, 들렸나]


static func reset() -> void:
	c = {"asked": 0, "cut": 0, "tells": 0, "silent": 0, "lost": 0}
	_last = {}
	_free = {}
	_met = {}
	if ON:
		FeedbackAudio.probe = _ask


static func _ask(kind: StringName, gap: float, _pitch: float, _db: float, key: bool) -> void:
	asked(kind, gap_of(Feedback.instance.bank if Feedback.instance else null, kind, gap, key), EnemyAttack.now_sec())


## 순수: 이 소리가 다시 날 수 있는 간격 (떼 소리의 흔들리는 간격은 가운데 값).
static func gap_of(bank: SoundBank, kind: StringName, gap: float, key: bool) -> float:
	if bank == null or key:
		return gap
	if gap > 0.0 and bank.crowd.has(kind):
		gap = maxf(gap, (bank.crowd_gap.x + bank.crowd_gap.y) * 0.5)
	return maxf(gap, float(bank.hard_gap.get(kind, 0.0)))


static func asked(kind: StringName, gap: float, now: float) -> void:
	c["asked"] += 1
	if now - float(_last.get(kind, -INF)) < gap:
		c["cut"] += 1
		return
	_last[kind] = now
	(_free.get_or_add(kind, []) as Array).append(now)


## 매 틱 (BotEyes.update 앞): 막 시작한 예고마다 (안 보이는 적도) 난 소리를 하나씩 붙인다.
static func tick(list: Array, now: float) -> void:
	if not ON:
		return
	if c.is_empty():
		reset()
	for a: EnemyAttack in _met.keys():
		if a.state != EnemyAttack.State.WINDUP:
			_met.erase(a)
	for e: Enemy in list:
		var a: EnemyAttack = e.attack
		if a != null and a.state == EnemyAttack.State.WINDUP and int((_met.get(a, [-1]) as Array)[0]) != a.windup_serial:
			_met[a] = [a.windup_serial, claim(kind_of(a), now)]
			c["tells"] += 1
			c["silent"] += 0 if bool(_met[a][1]) else 1


static func kind_of(a: EnemyAttack) -> StringName:
	var own := TellShowData.get_default().windup_sfx_for(a.data, a.tell_level)
	return own if own != &"" else EnemyActions.sfx_for(a.data, true)


static func claim(kind: StringName, now: float) -> bool:
	var q: Array = _free.get(kind, [])
	while not q.is_empty():
		if now - float(q.pop_front()) <= FRESH:
			return true
	return false


## 이 예고의 소리가 났나 (꺼졌으면 앞 봇처럼 늘).
static func heard(a: EnemyAttack) -> bool:
	return not ON or bool((_met.get(a, [-1, false]) as Array)[1])
