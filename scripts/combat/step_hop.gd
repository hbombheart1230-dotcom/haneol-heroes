class_name StepHop
extends RefCounted
## 걷는 동안 그림만 작게 통통 (메뚜기 졸병, 12-28 '떠 보이는 거': 다리는 거의 안 움직이는데 몸만 미끄러짐).
## 자리·빠르기·판정은 그대로, 그림자는 땅에. 진짜 뛰기(EnemyBehaviourData HOP, hop_height)는 따로 더해진다.
## 값은 EnemyData.step_hop_px (0 = 끔)·step_hop_sec.

const META := &"step_hop"
## 한 박 가운데 땅에 붙어 있는 몫 (통, 쉬고, 통).
const GROUND := 0.25


## 박자 u(0..1)에서 뜬 높이 몫 (0..1): 앞 GROUND 동안 땅, 나머지는 포물선.
static func arc(u: float) -> float:
	var k := clampf((u - GROUND) / (1.0 - GROUND), 0.0, 1.0)
	return 4.0 * k * (1.0 - k)


## 다음 박자: 걷는 동안 돈다. 멈추면 뜬 박을 마저 내려와 0에서 선다 (툭 떨어지지 않게).
static func next(u: float, delta: float, sec: float, walking: bool) -> float:
	if not walking and u <= GROUND:
		return 0.0
	var v := u + delta / maxf(sec, 0.05)
	if v < 1.0:
		return v
	return fmod(v, 1.0) if walking else 0.0


## EnemySprite.update가 갱신마다 부른다. off = 날아감·넘어짐 (바로 0).
static func tick(e: Enemy, delta: float, walking: bool, off: bool) -> void:
	if e.data.step_hop_px <= 0.0:
		return
	var u: float = e.get_meta(META, float(e._seed_id() % 5) * 0.2 if walking else 0.0)  # 무리가 한 박자로 뛰지 않게
	e.set_meta(META, 0.0 if off else next(u, delta, e.data.step_hop_sec, walking))


## 지금 뜬 높이 (세계 px).
static func lift(e: Enemy) -> float:
	if e.data == null or e.data.step_hop_px <= 0.0:
		return 0.0
	return e.data.step_hop_px * arc(float(e.get_meta(META, 0.0)))
