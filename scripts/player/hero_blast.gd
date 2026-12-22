class_name HeroBlast
extends RefCounted
## 필살 큰 밀기 한 번 (구루시마 태풍 막이, 12-22 사용자 "사슬 반대로 크게 밀어 데미지 없이"): px를 time초에 날리듯, 뒤에 slide_px를 slide_time초에
## 미끄러짐. 피해·무적·기절·벽 튕김 없음 — 막히면 그 자리에서 끝 (after_move).
## 조작을 뺏는 것은 밀리는 time초뿐 (0.35초 이하, 시험): 그동안 걷기·내닫기 없음, 누른 내닫기는 기억해 두었다 풀리는 순간 낸다.
## 내닫는 중(또는 우두머리 강타에 날아가는 중)에 걸리면 그것이 끝나는 때 시작한다 — 무적 내닫기로 지워지지 않게.
## HeroKnock을 쓰지 않는 이유: 그쪽은 무적·쓰러짐·벽 튕김·길의 적 타격이 한 몸이라 여기선 다 빼야 한다.

const BLOCKED_MAX := 3  ## 이만큼 잇달아 막혀야 벽 (둥근 소품을 스치는 한두 틱에 밀기가 끝나지 않게)
const PENDING_MAX := 1.0  ## 이 안에 시작 못 하면 버린다 (오래 쓰러져 있던 뒤 뜬금없이 밀리지 않게)

enum Phase { NONE, PENDING, PUSH, SLIDE }

var phase := Phase.NONE
## 시작한 수 (시험·그림).
var starts := 0
## 이번 밀기로 간 거리 (막힌 것 뺀, 시험·기록).
var moved := 0.0
var dir := Vector2.ZERO
var _px := 0.0
var _time := 0.3
var _slide_px := 0.0
var _slide_time := 0.1
var _t := 0.0
var _dash: Variant = null
var _aim: Callable  # 시작하는 순간 () → [방향, 거리]
var _blocked := 0


## aim: 있으면 정말 시작하는 순간(내닫기가 끝난 자리)에 [방향, 거리]를 다시 잰다 — 사슬을 넘어 내달은 뒤 옛 방향으로 밀려 사슬로 되돌아가지 않게.
func start(toward: Vector2, px: float, time: float, slide_px: float, slide_time: float, aim := Callable()) -> void:
	if toward.length_squared() < 0.0001 or px <= 0.0:
		return
	dir = toward.normalized()
	_px = px
	_aim = aim
	_time = maxf(time, 0.02)
	_slide_px = slide_px
	_slide_time = maxf(slide_time, 0.02)
	_t = 0.0
	_dash = null
	_blocked = 0
	moved = 0.0
	phase = Phase.PENDING


func stop() -> void:
	phase = Phase.NONE
	_dash = null
	_aim = Callable()


## 걷기·내닫기를 막는 동안 (밀리는 중만; 기다리는 동안엔 잇는 내닫기만 막힌다 — hold_dash).
func pushing() -> bool:
	return phase == Phase.PENDING or phase == Phase.PUSH


## 기다린 시간 (매 틱, 영웅이 무엇을 하든).
func tick(delta: float) -> void:
	if phase == Phase.PENDING:
		_t += delta
		if _t > PENDING_MAX:
			stop()


## 이번 틱 속도 (px/s). 내닫기·날아감이 아닐 때만 부른다 (PlayerMove.step) → 그때까지는 기다림.
func step(delta: float) -> Vector2:
	if phase == Phase.NONE or delta <= 0.0:
		return Vector2.ZERO
	if phase == Phase.PENDING:
		phase = Phase.PUSH
		_t = 0.0
		starts += 1
		if _aim.is_valid():
			var now: Array = _aim.call()
			if now.size() == 2:
				dir = now[0]
				_px = now[1]
	var span := _time if phase == Phase.PUSH else _slide_time
	var u0 := clampf(_t / span, 0.0, 1.0)
	_t += delta
	var u1 := clampf(_t / span, 0.0, 1.0)
	if phase == Phase.PUSH:
		if _t >= _time:
			phase = Phase.SLIDE
			_t = 0.0
		return dir * _px * (u1 - u0) / delta
	if _t >= _slide_time:
		phase = Phase.NONE
	return dir * _slide_px * (_ease(u1) - _ease(u0)) / delta


static func _ease(u: float) -> float:
	return 1.0 - (1.0 - u) * (1.0 - u)


## 움직인 뒤: 가려던 만큼의 0.4배도 못 간 것이 이어지면 (벽·전장 끝) 거기서 끝. 튕기지 않는다.
func after_move(went: Vector2, want: Vector2) -> void:
	if phase != Phase.PUSH and phase != Phase.SLIDE:
		return
	moved += went.dot(dir)
	var along := want.dot(dir)
	_blocked = _blocked + 1 if along > 1.0 and went.dot(dir) < along * 0.4 else 0
	if _blocked >= BLOCKED_MAX:
		phase = Phase.NONE


## 밀리는 동안 누른 내닫기를 기억한다 (마지막 것). 기억했으면 true.
func hold_dash(d: Vector2) -> bool:
	if not pushing():
		return false
	_dash = d
	return true


## 풀렸으면 기억한 내닫기를 한 번 꺼낸다 (없으면 null).
func take_dash() -> Variant:
	if pushing() or _dash == null:
		return null
	var d: Variant = _dash
	_dash = null
	return d
