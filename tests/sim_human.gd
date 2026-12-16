class_name SimHuman
extends RefCounted
## 사람 닮은 봇 (HH_HUMAN=1, 난이도 세션 2026-12-04 — 사용자 "저렇게 쉽지 않은데"): 피하기 봇(SimDodge)이 사람보다 잘하는 곳을 줄인다.
## 값은 EnemyAIData가 아니라 봇 쪽이라 여기 상수로 (게임 데이터가 아님). 끄면 SimDodge는 예전 그대로.
## 1. 화면 밖 예고는 못 본다 (보이는 화면이 있을 때만 — 자동 플레이. 카메라 없는 시뮬은 다 보임).
## 2. 반응 지연: 처음 보인 뒤 REACT_MIN~REACT_MAX초 지나야 알아챈다. 그 전에 예고가 끝나면 못 피한다.
## 3. 붐빔 놓침: 처음 볼 때 보이는 예고가 n개면 놓칠 확률 = miss + CROWD × (n − 1), 최대 MISS_CAP.
## 4. 피할 방향: 24방향 훑기 없이 바깥/옆 한 방향 + ±AIM_ERR_DEG 오차.
## 5. 바닥 예고가 없을 때 (TellShowData 가·다, 메인 12-05): 사람이 보는 몸짓·방향·소리만 — 영역 끝을 모른다.
##    바닥을 '안다' = 예고 내내 바닥이 보임, 또는 다(늦게 뜨는 바닥)에서 뜬 뒤 이 공격의 반응 지연만큼 지남.
##    모르면: 적(쿵은 떨어질 자리)에서 영웅 쪽으로 실제 영역 끝까지의 거리를 공격마다 ±EDGE_ERR 틀리게 짐작해 그 안이면 맞는다고 본다.
##    EDGE_ERR는 짐작값 (사람 실험값 없음).
## 6. 예고가 도중에 꺾이면 (지옥 방향 틀기 BossHell, 메인 12-06): 사람은 처음 본 방향으로 피할 길을 정해 두었다가, 꺾인 것을 보고
##    다시 반응 지연(REACT_MIN~REACT_MAX)만큼 지나야 새 방향으로 고친다. 그동안은 처음 본 줄로 맞을지 본다 (꺾인 뒤 영역을 바로 알던 것 고침).

const REACT_MIN := 0.25
const REACT_MAX := 0.45
const CROWD := 0.08
const MISS_CAP := 0.8
const AIM_ERR_DEG := 20.0
## 알아챈 뒤 이보다 짧게 남았으면 못 피한 것으로 (내닫기에 드는 시간).
const LATE := 0.05
## 바닥 없이 영역 끝을 짐작하는 오차 (공격마다 고정, ±).
const EDGE_ERR := 0.3

static var ON: bool = OS.get_environment("HH_HUMAN") == "1"
## 5번(바닥 없을 때 짐작)을 끄려면 HH_HUMAN_FLOOR=0 (12-05 전 사람 봇과 견줄 때).
static var FLOOR_ON: bool = OS.get_environment("HH_HUMAN_FLOOR") != "0"
## 예고 → 알아채는 순간의 남은 예고 시간 (음수면 끝나기 전에 못 알아챔).
static var _notice := {}
## 예고 → [반응 지연, 영역 끝 짐작 배율].
static var _judge := {}
## 예고 → 처음 알아챈 겨눔 방향 (6번).
static var _seen_dir := {}
## 예고 → [꺾임을 본 때의 남은 예고, 다시 반응 지연] (6번, 아직 고치기 전).
static var _turn := {}
## 6번을 끄려면 HH_HUMAN_TURN=0 (12-06 전 사람 봇과 견줄 때).
static var TURN_ON: bool = OS.get_environment("HH_HUMAN_TURN") != "0"
## 7. 무력화 체크 읽기 (HH_HUMAN_READ_CHECK=1, 메인 12-10 "마구 치면 풀림"): 틀 우두머리의 필살 셈 동안 창 거리(check_window_reach)
##    바로 밖에서 기다리다, 잠기지 않은 받아치기 창이 열리면 READ_MIN~READ_MAX초 뒤에야 친다 (창 0.4초라 늦으면 놓침). 끄면 예전 마구 치기.
static var READ_CHECK: bool = OS.get_environment("HH_HUMAN_READ_CHECK") == "1"
const READ_MIN := 0.2
const READ_MAX := 0.4
## 창 기다릴 때 창 거리보다 이만큼 안쪽에 선다 (px).
const READ_IN := 15.0
## 우두머리 → [본 창 번호, 쳐도 되는 판 시각].
static var _win := {}
## 이보다 덜 틀어졌으면 꺾임으로 안 봄 (도).
const TURN_SEE_DEG := 5.0


static func reset() -> void:
	_win.clear()
	_notice.clear()
	_judge.clear()
	_seen_dir.clear()
	_turn.clear()
	SimHabits.reset()


static func forget(a: EnemyAttack) -> void:
	_notice.erase(a)
	_judge.erase(a)
	_seen_dir.erase(a)
	_turn.erase(a)


## 화면 안에 보이는지 (카메라·보이는 화면이 없으면 true).
static func visible(sim: BossSim, e: Node2D) -> bool:
	if sim.spawner == null or not sim.spawner.is_inside_tree():
		return true
	var half := sim.spawner.view_half()
	var cam := sim.spawner.get_viewport().get_camera_2d()
	if half == Vector2.INF or cam == null:
		return true
	var d := e.global_position - cam.get_screen_center_position()
	return absf(d.x) <= half.x and absf(d.y) <= half.y


## 처음 보였을 때 한 번: 놓칠지 정하고 알아챌 때를 적는다. 반환 = 놓침.
static func first_look(sim: BossSim, a: EnemyAttack, list: Array) -> bool:
	var n := 0
	for o in list:
		var oa: EnemyAttack = o.attack
		if oa and oa.state == EnemyAttack.State.WINDUP and visible(sim, o):
			n += 1
	var delay := randf_range(REACT_MIN, REACT_MAX)
	var left := a.windup_left() - delay
	_notice[a] = left
	_judge[a] = [delay, randf_range(1.0 - EDGE_ERR, 1.0 + EDGE_ERR)]
	_seen_dir[a] = a.aim_dir
	var p := minf(sim.miss_rate + CROWD * float(maxi(n - 1, 0)), MISS_CAP) if sim.miss_rate > 0.0 else 0.0
	return randf() < p or left <= LATE


## 피할 때 (남은 예고가 이것 이하가 되면): 봇 REACT와 알아챈 때 중 늦은 쪽.
static func react_at(a: EnemyAttack) -> float:
	return minf(BossSim.REACT, float(_notice.get(a, BossSim.REACT)))


static func aim(dir: Vector2) -> Vector2:
	return dir.rotated(deg_to_rad(randf_range(-AIM_ERR_DEG, AIM_ERR_DEG)))


## 사람이 보기에 이 예고를 맞을지 (SimDodge.sees 대신). 바닥을 알면 실제 영역, 모르면 몸짓으로 짐작한 끝.
static func threat(a: EnemyAttack, p: Vector2) -> bool:
	if a == null or a.state != EnemyAttack.State.WINDUP:
		return false
	p = believed_pos(a, p)  # 6번: 꺾임을 아직 못 고쳤으면 처음 본 줄 기준 (영웅 자리를 거꾸로 돌려 견줌)
	if not FLOOR_ON or a.is_shoot() or floor_known(a):
		return SimDodge.sees(a, p)
	var j: Array = _judge.get(a, [REACT_MIN, 1.0])
	var c := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var off := p - c
	if off.length_squared() < 1.0:
		return true
	return off.length() <= edge(a, c, off.normalized()) * float(j[1])


## 6번: 예고가 처음 본 방향에서 꺾였는데 다시 반응 지연이 아직이면, 처음 본 줄로 보았을 때의 영웅 자리 (aim_origin 축으로 거꾸로 돌림).
## 고칠 때가 지났으면 새 방향을 '본 방향'으로 삼고 p 그대로. 꺾임이 없으면 p 그대로 (난수도 안 씀 — 보통·어려움 판은 예전과 같다).
static func believed_pos(a: EnemyAttack, p: Vector2) -> Vector2:
	if not TURN_ON or not _seen_dir.has(a):
		return p
	var sd: Vector2 = _seen_dir[a]
	var ang := sd.angle_to(a.aim_dir)
	if absf(ang) < deg_to_rad(TURN_SEE_DEG):
		return p
	if not _turn.has(a):
		_turn[a] = [a.windup_left(), randf_range(REACT_MIN, REACT_MAX)]
	var t: Array = _turn[a]
	if float(t[0]) - a.windup_left() >= float(t[1]):  # 다시 알아챔: 새 방향으로 고침
		_seen_dir[a] = a.aim_dir
		_turn.erase(a)
		return p
	return a.aim_origin + (p - a.aim_origin).rotated(-ang)


## 바닥을 아는가: 가(없음)는 남기는 공격만, 다(늦게 뜸)는 뜬 뒤 반응 지연만큼 지났을 때, 그 밖은 늘.
static func floor_known(a: EnemyAttack) -> bool:
	var ts := TellShowData.get_default()
	match ts.mode_for(a.tell_level):
		TellShowData.Mode.NONE:
			return ts.keeps_floor(a.data)
		TellShowData.Mode.LATE:
			var j: Array = _judge.get(a, [REACT_MIN, 1.0])
			return ts.keeps_floor(a.data) or ts.late_window - a.windup_left() >= float(j[0])
	return true


## c에서 u 방향으로 실제 영역 끝까지 거리 (10px 간격, 최대 900).
static func edge(a: EnemyAttack, c: Vector2, u: Vector2) -> float:
	var r := 0.0
	var k := 10.0
	while k <= 900.0:
		if a.contains(c + u * k):
			r = k
		k += 10.0
	return r


## 7번: 지금 쳐도 되나 (손 탭·모으기). 읽기 모드에서 틀 우두머리 셈 동안엔 잠기지 않은 창이 열리고 반응 지연이 지난 뒤만.
static func may_hit(boss: Enemy, now: float) -> bool:
	if SimHabits.backing(now):  # 버릇 1: 물러서는 동안 안 침
		return false
	if not reading(boss):
		return true
	if not BossCheckWindows.live(boss):
		return false
	var n := int(boss.get_meta(BossCheckWindows.OPENED, 0))
	var w: Array = _win.get(boss, [-1, INF])
	if int(w[0]) != n:
		w = [n, now + randf_range(READ_MIN, READ_MAX)]
		_win[boss] = w
	return now >= float(w[1])


## 7번: 서 있을 거리 (읽기 모드 셈 동안엔 창 거리(게임과 같은 BossCheckWindows.reach) 바로 안쪽, 탭 거리 넘지 않게 — 원거리 영웅은
## 자기 사거리에서 기다림. 창이 살아 있으면 평소 거리).
static func hold_dist(boss: Enemy, want: float, tap: float = INF) -> float:
	if not reading(boss) or BossCheckWindows.live(boss):
		return want
	return minf(BossCheckWindows.reach(MetaRef.valid(boss.target) as Player, BossFrame.of(boss)) - READ_IN, tap)


static func reading(boss: Enemy) -> bool:
	return READ_CHECK and boss != null and is_instance_valid(boss) and BossBreakCheck.checking(boss) 		and BossCheckWindows.on(BossFrame.of(boss))

