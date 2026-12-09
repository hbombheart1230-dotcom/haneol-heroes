class_name SimDashFirst
extends RefCounted
## 사람 봇 '빠지고 치기형' 프로필 dash_first (메인 12-08, 사용자 "내가 내닫기로 먼저 피하고 치는 습관이 많아서였어.
## 내닫기 쿨이 걸리면 쳐 맞는 거였어. 봇은 파고들다가 빠질 때만 빠지더라."). 사람 봇(HH_HUMAN=1) 위에 얹는다:
## 1. 맞을 예고를 알아채면 (반응 지연 뒤) 끝 무렵까지 기다리지 않고 바로 남은 내닫기로 빠진다.
## 2. 적이 CLOSE px 안으로 붙으면 남은 내닫기로 먼저 빠진 뒤 다시 붙어 친다 (CLOSE_GAP초에 한 번까지).
## 3. 피해야 하는데 내닫기가 다 쿨이면 그 방향으로 걸어서 피한다 (기존 봇은 그 자리에 선다).
## 켜기: HH_HUMAN_PROFILE=dash_first, 또는 같은 러너 짝 ApVariants "dash_first". 값은 봇 쪽 상수 (게임 데이터 아님, 짐작값).

const CLOSE := 110.0
const CLOSE_GAP := 0.8
const META := &"dash_first_close_at"

static var ON: bool = OS.get_environment("HH_HUMAN_PROFILE") == "dash_first"


## 예고를 알아챈 남은 시간 (켜져 있으면 알아채자마자, 아니면 기존 react 그대로).
static func react(a: EnemyAttack, base: float) -> float:
	if not ON:
		return base
	return maxf(base, float(SimHuman._notice.get(a, base)))


## 피할 예고가 없을 때: 붙은 적이 있으면 남은 내닫기로 먼저 빠진다. 빠졌으면 true.
static func close_dash(sim: BossSim, list: Array) -> bool:
	if not ON or sim.player.dash == null or not sim.player.dash.can_consume():
		return false
	var now := EnemyAttack.now_sec()
	if now - float(sim.player.get_meta(META, -INF)) < CLOSE_GAP:
		return false
	var pos := sim.player.global_position
	var away := Vector2.ZERO
	for e in list:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.data == null or en.health == null or en.health.is_dead():
			continue
		if BossSim._fixture(en.data):
			continue
		var off := pos - en.global_position
		if off.length() <= CLOSE + en.body_radius:
			away += off.normalized() if off.length_squared() > 0.01 else Vector2.DOWN
	if away == Vector2.ZERO:
		return false
	sim.player.set_meta(META, now)
	sim.player.request_dash(away.normalized() if away.length_squared() > 0.0001 else Vector2.DOWN)
	return true


## 피할 예고인데 내닫기가 다 쿨이면 걸어서 (걸었으면 true).
static func walk_out(sim: BossSim, dir: Vector2) -> bool:
	if not ON or sim.player.dash == null or sim.player.dash.can_consume():
		return false
	sim.player.set_move_input(dir.normalized())
	return true
