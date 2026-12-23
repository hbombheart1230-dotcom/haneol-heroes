class_name HeroKnock
extends RefCounted
## 영웅 날아감·뜸 상태 (HeroKnockData, 순수 계산): 날기(FLY) → 쓰러짐(DOWN) → 일어남. Player가 속도를 받아 쓴다.
## 그림(HeroKnockFx)은 starts·walls·lands 수가 늘어난 것을 보고 자취·먹 튐·먼지를 낸다 (판정과 무관).

enum Phase { NONE, FLY, DOWN }
## 공중에서 도는 꼴 (그림만, HeroKnockPose): 옆으로 빙글 / 뒤로 재주.
enum Turn { NONE, SPIN, FLIP }

var phase := Phase.NONE
## HeroKnockData.Knock.FLY / LAUNCH.
var kind := 0
var starts := 0
var walls := 0
var turn := Turn.NONE
var turn_sign := 1.0
var lands := 0
## 날아가는 길에서 이미 친 적 (instance id).
var hit_ids := {}
var _d: HeroKnockData
var _dir := Vector2.ZERO
var _dist := 0.0
var _time := 0.3
var _height := 0.0
var _t := 0.0
var _ease := true
var _bounced := false
var _since_land := 0.0
var _down_left := 0.0
var _invuln_left := 0.0
var _tech_queued := false
var _teched := false
var _since_start := 0.0
## 붙잡힘 남은 초 (grab: 날기 전 그 자리).
var _hold_left := 0.0
## 벽에 박혔는데 아직 부르는 쪽(HeroKnockRun)이 멈춤·흔들림·소리를 안 냈다 (take_wall).
var _wall_fresh := false


## dir 쪽으로 날리기 시작 (kind = FLY / LAUNCH / EDGE / SLAM / PUSH — PUSH는 FLY와 같은 거리·시간, 그림만 다름). 이미 날거나 쓰러져 있으면 새로 처음부터.
## EDGE는 dist(px, 화면 끝까지 — HeroKnockRun.edge_px)를 간 뒤 그 자리에서 벽 튕김.
func start(k: int, dir: Vector2, d: HeroKnockData, dist: float = -1.0) -> void:
	_d = d
	kind = k
	_dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.DOWN
	var launch := k == HeroKnockData.Knock.LAUNCH
	_dist = d.launch_px if launch else d.fly_px
	_time = maxf(d.launch_time if launch else d.fly_time, 0.02)
	_height = d.launch_height if launch else d.fly_lift
	if k == HeroKnockData.Knock.EDGE:
		_dist = clampf(dist, d.edge_min_px, d.edge_max_px) if dist >= 0.0 else d.fly_px
		_time = maxf(d.edge_time, 0.02)
		_height = d.edge_lift
	elif k == HeroKnockData.Knock.SLAM:  # 그 자리에서 눌려 눕는다 (안 뜸)
		_dist = 0.0
		_time = maxf(d.slam_time, 0.02)
		_height = 0.0
	elif k == HeroKnockData.Knock.PUSH:
		_height = 0.0
	turn = Turn.NONE
	turn_sign = 1.0
	_since_start = 0.0
	_wall_fresh = false
	_ease = not launch  # 날아감은 처음 빠르고 끝에서 선다, 뜸은 고르게 흐른다
	_t = 0.0
	_bounced = false
	_tech_queued = false
	_teched = false
	hit_ids.clear()
	_hold_left = 0.0
	phase = Phase.FLY
	starts += 1


## 붙잡힘 (와키자카 필살 잡기, BossPilsalDodge): hold초 그 자리 (날기 상태라 걷기·내닫기·기술 없음, 무적) 뒤 dir로 날기 (d 수치).
func grab(hold: float, dir: Vector2, d: HeroKnockData) -> void:
	start(HeroKnockData.Knock.FLY, dir, d)
	_hold_left = maxf(hold, 0.0)


func held() -> bool:
	return phase == Phase.FLY and _hold_left > 0.0


func active() -> bool:
	return phase != Phase.NONE


func flying() -> bool:
	return phase == Phase.FLY


## 날거나 쓰러진 동안 + 일어난 뒤 잠깐 무적.
func invulnerable() -> bool:
	return phase != Phase.NONE or _invuln_left > 0.0


func dir() -> Vector2:
	return _dir


## 날기 진행 0~1.
func progress() -> float:
	return clampf(_t / _time, 0.0, 1.0) if phase == Phase.FLY else (1.0 if phase == Phase.DOWN else 0.0)


## 지금 뜬 높이(px, 그림만): 날기 동안 포물선.
func lift() -> float:
	if phase != Phase.FLY:
		return 0.0
	var u := progress()
	if kind == HeroKnockData.Knock.FLY and _d.fly_air > 0.0:
		u = minf(u / _d.fly_air, 1.0)  # 먼저 땅에 닿고 나머지는 미끄러진다
	if kind == HeroKnockData.Knock.LAUNCH:
		return _height * (1.0 - pow(absf(2.0 * u - 1.0), _d.launch_hang))  # 빨리 솟아 꼭대기에 머문다
	return 4.0 * _height * u * (1.0 - u)


## 처음 날아간 쪽 (벽에 튕겨 나오는 중에도 그대로 — 몸 방향).
func fly_dir() -> Vector2:
	return -_dir if _bounced else _dir


func bounced() -> bool:
	return _bounced


## 맞은 뒤 / 착지 뒤 지난 초, 쓰러져 남은 초 (그림용).
func since_start() -> float:
	return _since_start


func since_land() -> float:
	return _since_land


func down_left() -> float:
	return _down_left


## 눕지 않고 발로 버티는 날기인가 (화면 끝 밀침, 잡아 던지기처럼 쓰러짐 0).
func on_feet() -> bool:
	return kind == HeroKnockData.Knock.EDGE or (_d != null and _d.down_time <= 0.0)


## 낙법으로 일어났나 (마지막 쓰러짐에서).
func teched() -> bool:
	return _teched


func _s(u: float) -> float:
	return 1.0 - (1.0 - u) * (1.0 - u) if _ease else u


## 이번 프레임 속도 (px/s). 시간도 흐른다.
func step(delta: float) -> Vector2:
	_invuln_left = maxf(_invuln_left - delta, 0.0)
	_since_start += delta
	if phase == Phase.DOWN:
		_since_land += delta
		_down_left -= delta
		if _down_left <= 0.0:
			_stand()
			return Vector2.ZERO
		return _skid(delta)
	if phase != Phase.FLY or delta <= 0.0:
		return Vector2.ZERO
	if _hold_left > 0.0:  # 붙잡힘: 아직 날지 않는다
		_hold_left -= delta
		return Vector2.ZERO
	var u0 := clampf(_t / _time, 0.0, 1.0)
	_t += delta
	var u1 := clampf(_t / _time, 0.0, 1.0)
	var v := _dir * _dist * (_s(u1) - _s(u0)) / delta
	if _t >= _time:
		if kind == HeroKnockData.Knock.EDGE and not _bounced:
			wall_hit()  # 화면 끝에 닿았다: 보이지 않는 벽에 박혀 튕김
		else:
			_land()
	return v


## 내려찍혀 누운 채 미끄러지는 이번 프레임 속도 (처음 빠르고 끝에서 선다).
func _skid(delta: float) -> Vector2:
	if kind != HeroKnockData.Knock.SLAM or _d.slam_px <= 0.0 or delta <= 0.0:
		return Vector2.ZERO
	var a := clampf((_since_land - delta) / maxf(_d.slam_skid, 0.001), 0.0, 1.0)
	var b := clampf(_since_land / maxf(_d.slam_skid, 0.001), 0.0, 1.0)
	return _dir * _d.slam_px * (_s(b) - _s(a)) / delta


## 날아가다 막혔다 (벽·전장 끝): 한 번만 반대로 살짝 튕긴다. 튕겼으면 true (부르는 쪽이 박힘 멈춤·흔들림).
func wall_hit() -> bool:
	var edge := kind == HeroKnockData.Knock.EDGE
	if phase != Phase.FLY or _bounced or (kind != HeroKnockData.Knock.FLY and kind != HeroKnockData.Knock.PUSH and not edge) or _hold_left > 0.0:
		return false
	_bounced = true
	_dir = -_dir
	_dist = _d.edge_bounce_px if edge else _d.bounce_px
	_time = maxf(_d.edge_bounce_time if edge else _d.bounce_time, 0.02)
	_height = 0.0
	_t = 0.0
	walls += 1
	_wall_fresh = true
	return true


## 밀리다 막혔다 (우두머리 밀치기, HeroKnockRun.push_blocked): 화면 끝 벽 튕김과 같게 into 반대로 되튀고 짧게 휘청.
func bounce_off(into: Vector2, d: HeroKnockData) -> void:
	start(HeroKnockData.Knock.EDGE, -into, d, 0.0)
	_bounced = true
	_dist = d.edge_bounce_px
	_time = maxf(d.edge_bounce_time, 0.02)
	_height = 0.0
	walls += 1
	_wall_fresh = true


## 벽 박힘을 한 번만 받는다 (부르는 쪽이 멈춤·흔들림·소리를 낼 때). 새로 박혔으면 true.
func take_wall() -> bool:
	var w := _wall_fresh
	_wall_fresh = false
	return w


## 화면 끝 밀침 중 (EDGE, 날기) — 카메라가 따라가지 않고 멈춰 있게 (Feedback).
func holds_camera() -> bool:
	return phase == Phase.FLY and kind == HeroKnockData.Knock.EDGE


## 내닫기를 눌렀다: 착지 직후 tech_window 안이면 바로 일어나고 true (그 내닫기를 한다).
## 착지 전 tech_early 안이면 받아 두고 착지에 바로 일어난다 (이번 내닫기는 안 함). 그 밖엔 false (내닫기 안 됨).
func request_tech() -> bool:
	if _d == null:
		return false
	if phase == Phase.DOWN and _since_land <= _d.tech_window:
		_teched = true
		_stand()
		return true
	if phase == Phase.FLY and not _bounced and _time - _t <= _d.tech_early:
		_tech_queued = true
	return false


func _land() -> void:
	lands += 1
	_since_land = 0.0
	if _tech_queued:
		_teched = true
		_stand()
		return
	phase = Phase.DOWN
	_down_left = _d.down_time
	if kind == HeroKnockData.Knock.EDGE:
		_down_left = _d.edge_stagger  # 화면 끝: 짧은 비틀거림
	elif kind == HeroKnockData.Knock.SLAM:
		_down_left = _d.slam_down


func _stand() -> void:
	phase = Phase.NONE
	_invuln_left = _d.rise_invuln if _d else 0.0


## 구역 넘기·판 끝: 바로 끝 (무적도 없음).
func stop() -> void:
	phase = Phase.NONE
	_wall_fresh = false
	_hold_left = 0.0
	_invuln_left = 0.0
