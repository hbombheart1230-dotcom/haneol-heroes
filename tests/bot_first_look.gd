class_name BotFirstLook
extends RefCounted
## 첫눈에 놓침 (봇 23-사람 후보, 12-26). 지금 봇은 함께 보이는 예고 하나마다 놓칠 확률을 더하는데, 그 예고가 방금 떴는지 가리지 않는다.
## 사람은 바로 앞에 딴 것이 떴을 때만 크게 놓친다: 움직이는 것 여럿을 쫓으며 갑자기 뜬 점에 단추를 누를 때, 0.1초 앞에 딴 것이 뜨면
## 15~51%p 더 놓치고 1.5~2.5초 앞이면 0.6~5.8%p (Pichlmeier·Pfeiffer 2021, J Vision 21(8):16, 원문 확인).
##  HH_BOT_NOTICE_WIN=1.0 : 이 초 안에 뜬 다른 예고만 센다 (0 = 예전 그대로). 0.1초와 1.5초 사이의 자료는 없다 → 길이는 [짐작].
##  HH_BOT_NOTICE_GAIN    : 방금 뜬 하나마다 더하는 몫의 배수. 평균 놓침이 예전과 같아지게 정한다 (look 셈의 was/now).
##  HH_BOT_MISS_X=0.5·2   : 놓칠 확률 모두에 곱함. 이 봇의 숫자가 놓침 값에 얼마나 흔들리는지 보는 데만 쓴다.
## 실험의 점은 0.1초만 뜨는 작은 점이라 크기(몇 %)는 옮기지 않고 모양만 빌린다.

static var WIN: float = float(OS.get_environment("HH_BOT_NOTICE_WIN"))
static var GAIN: float = float(OS.get_environment("HH_BOT_NOTICE_GAIN")) if OS.get_environment("HH_BOT_NOTICE_GAIN") != "" else 1.0
static var X: float = float(OS.get_environment("HH_BOT_MISS_X")) if OS.get_environment("HH_BOT_MISS_X") != "" else 1.0

## n 처음 본 예고, was 예전 셈의 놓칠 확률 합, win05·win10 0.5초·1.0초 안에 뜬 것만 센 합 (GAIN 1), now 실제로 쓴 합
## others 함께 보인 다른 예고 수, new05·new10 그 가운데 방금 뜬 수
static var c := {}


static func reset() -> void:
	c = {"win": WIN, "gain": GAIN, "x": X, "n": 0, "was": 0.0, "win05": 0.0, "win10": 0.0, "now": 0.0, "others": 0, "new05": 0, "new10": 0}


## 순수: 놓칠 확률. others = 세는 다른 예고 수, gain = 그 하나의 몫 배수.
static func chance(base: float, crowd: float, others: int, gain: float, x: float) -> float:
	return base if base >= 1.0 else minf((base + crowd * gain * others) * x, BotProfile.MISS_CAP)


## 순수: 다른 예고들이 뜬 뒤 흐른 초 가운데 win초 안인 수.
static func fresh(ages: Array, win: float) -> int:
	return ages.filter(func(t: float) -> bool: return t <= win).size()


## 이 예고를 처음 본 순간의 놓칠 확률. ages = 함께 보이는 다른 예고마다 봇 눈에 뜬 지 몇 초.
static func roll(ages: Array, base: float, crowd: float) -> float:
	if c.is_empty():
		reset()
	var was := BotEyes.miss_chance(base, crowd, ages.size() + 1)
	var out := chance(base, crowd, fresh(ages, WIN) if WIN > 0.0 else ages.size(), GAIN if WIN > 0.0 else 1.0, X)
	c["n"] += 1
	c["was"] += was
	c["win05"] += chance(base, crowd, fresh(ages, 0.5), 1.0, 1.0)
	c["win10"] += chance(base, crowd, fresh(ages, 1.0), 1.0, 1.0)
	c["now"] += out
	c["others"] += ages.size()
	c["new05"] += fresh(ages, 0.5)
	c["new10"] += fresh(ages, 1.0)
	return out


## 함께 보이는 다른 예고마다 봇 눈에 뜬 지 몇 초 (아직 안 적힌 것 = 이 틱에 뜬 것 = 0).
static func ages(sim: BossSim, list: Array, me: EnemyAttack, now: float) -> Array:
	var out: Array = []
	for o: Enemy in list:
		if o.attack and o.attack != me and o.attack.state == EnemyAttack.State.WINDUP and SimHuman.visible(sim, o):
			out.append(now - float((BotEyes._info[o.attack] as Dictionary)["seen"]) if BotEyes._info.has(o.attack) else 0.0)
	return out
