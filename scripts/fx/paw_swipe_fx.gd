class_name PawSwipeFx
extends RefCounted
## 둥근 자리를 후려치는 손 (30, 오이당 앞발): BossElementFx에서 뗌. BossHitFx.strike가 부른다. 그림만 — 판정은 읽기만.

## 둥근 자리를 후려친 길 (EnemyFxSet.hits에 ElementStrokeData, 30 오이당 앞발): 판정 원을 옆으로 가로지르는 나란한 세 줄 — 물갈퀴 손가락 셋이 긁고 갔다.
## 손이 온 쪽(track.side_px)에서 반대쪽으로. 자는 원 반지름: 휘두르는 축이 원 가운데에서 몸 쪽으로 물러난 만큼, 바깥 줄의 바깥 끝, 줄마다 몸 쪽으로 물러남.
## 세 줄이 원을 바깥 끝부터 몸 쪽까지 고르게 덮는다 — 예고가 거의 없는 지옥에서도 그림이 맞는 넓이를 말하게 (처음엔 바깥 절반이 비었다).
const BACK := 0.57
const OUT := 1.5
const GAP := 0.54
## 획 그림에서 먹이 찬 몫 (폭의 절반쯤): 보이는 줄은 폭보다 가늘다 — 덮는 넓이는 이것으로 센다 (37).
const FILL := 0.55
## 줄마다 벌어진 각 (안쪽 줄은 원 안에 들게 짧다), 굵기 배, 늦음 (초).
const DEGS: Array[float] = [82.0, 90.0, 74.0]
## 바깥 줄만 굵게 (39): 안쪽 두 줄은 큰 몸과 영웅에 가려, 보이는 것은 바깥 한 줄이다. 굵어진 만큼 안쪽으로.
const BROAD: Array[float] = [1.5, 1.15, 1.0]
const W: Array[float] = [1.0, 1.0, 1.0]
## 4단계의 덧줄: 바깥 줄과 가운데 줄 사이를 메우는 가는 줄 (원 안). 물러남(GAP의 배), 굵기 배.
const MORE := Vector2(0.88, 0.5)
const LATE: Array[float] = [0.01, 0.0, 0.02]
const SPLASH_AT := 0.03  ## 진흙이 튀는 때 (초): 줄이 맞는 틀에 다 그어져 있어 (37) 손 앞머리도 그때 멈춘다


static func strike(e: Enemy, d: EnemyAttackData, look: ElementStrokeData, splash: BossHitData = null, tier: int = 0) -> bool:
	var f := Feedback.instance
	if f == null or f.fx == null:
		return false
	var aim := e.attack.target_point - e.global_position
	aim = aim.normalized() if aim.length() > 1.0 else Vector2.DOWN
	var side := signf(d.track.side_px) if d.track and d.track.side_px != 0.0 else BossElementFx.next_side(e)
	var w := FxWeightData.data()
	for n in DEGS.size() + w.again(tier):  # 4단계: 한 줄 더 (둘째 줄 뒤)
		var i := mini(n, DEGS.size() - 1)
		var from := e.attack.target_point - aim * d.radius * back(n)
		for s in ElementStrokeFx.cone(UnderBody.of(e), look, from, aim, d.radius * OUT, DEGS[i], side, 0, (W[i] if n == i else MORE.y) * w.line_k(tier)):
			if n == i:
				s.radius -= s.width * (BROAD[i] - 1.0) * 0.5
				s.width *= BROAD[i]
			s.uv = look.band_crop
			s.delay = LATE[i]
			s.z_as_relative = true  # 대장 그늘(몸과 같은 층) 위, 몸 그림 아래: 바닥 층(절대 0)에 두면 그늘에 덮여 안쪽 줄이 묻혔다 (37)
			s.z_index = 0
	if splash:  # 손 앞머리가 멈출 때
		var tip := head(e.attack.target_point, aim, d.radius, side)
		var who: WeakRef = weakref(e)
		var r := d.radius * 0.55
		TickDelay.after(f.fx, SPLASH_AT, func() -> void:
			var body := who.get_ref() as Enemy
			UnderBody.above(body, BossHitFx.play(splash, tip, r, 0.0, body)))
	return true


## 긁는 손의 앞머리가 멈추는 자리 (가운데 줄의 끝 쪽, 순수): 진흙이 여기서 튀어 오른다.
static func head(at: Vector2, aim: Vector2, r: float, side: float) -> Vector2:
	return at - aim * r * (BACK + GAP) + aim.rotated(side * deg_to_rad(30.0)) * r * (OUT - 0.12)


## n째 줄의 휘두르는 축이 원 가운데에서 몸 쪽으로 물러난 몫 (순수).
static func back(n: int) -> float:
	return BACK + GAP * (float(n) if n < DEGS.size() else MORE.x)
