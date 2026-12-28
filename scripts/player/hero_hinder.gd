class_name HeroHinder
extends RefCounted
## 대장 필살 원소 길막기가 영웅에게 거는 것 (docs/design/boss_pilsal_hindrance.md, 12-22 사용자 승인 — 구루시마 태풍 첫 사용).
## 걷기 막기 · 바람 밀림(px/s) · 내닫기 거리 배. 거는 쪽(PilsalHindranceRun)이 매 틱 hold()로 다시 걸고, 안 걸면 hold초 뒤 저절로 풀린다:
## 필살이 끊기거나 대장·영웅이 쓰러지거나 구역이 넘어가도 값이 남지 않는다 (다시 걸 이가 없으면 풀림).
## CcGuard 끌림 칸을 쓰지 않는 이유: 그 칸은 하나라 다른 적의 끌림과 서로 덮고, 내닫기로 끊기면 돌풍이 남은 동안 돌아오지 않는다.
## 밀림은 내닫기 중엔 없다 (PlayerMove.step이 내닫기 밖에서만 더함 — FixedGiant.drift와 같은 자리).

var _left := 0.0
var _push := Vector2.ZERO
var _block := false
var _dash_k := 1.0
var blast := HeroBlast.new()  # 큰 밀기 한 번 (돌풍 hold와 따로 흐름)
var _lean_blast := Vector2.ZERO
var _hush := 0.0  # 저절로 나가는 공격을 쉬는 남은 초
## 손에 매달려 버둥거리는 각 (도, 0 = 아님, 그림만 — 갈다합 29). 0이 아니면 들린 높이도 곧장 다 오른다 (HeroCcReact).
var wriggle := 0.0
## 떠오르고 눕는 빠르기 (그림만, 1 = 가운데에서 꼭대기, 작을수록 맞자마자 뜬다 — 배 튕기기 33). fling 뒤에 켠다.
var air_rise := 1.0
var _lift := 0.0
var _air := 0.0
## 삼켜짐 (BossSwallow 12-23): 손을 아예 못 쓰는 동안. carry = 그동안 끌려 들어가는 속도(px/s), struggles = 그동안 두드린 수 (이어서 셈).
var carry := Vector2.ZERO
var struggles := 0
var _lock := 0.0
## 젖은 바닥 (SlipField 12-23): 걷던 빠르기가 죽는 데 걸리는 시간(초).
var slip_time := 0.0
var braced := false  # 끌림을 무릎 굽혀 버틴다 (그림만, 구루시마 바람 31). hold 뒤에 켠다
## 전장 바람 (눈보라, EventField): 부는 쪽과 이어서 밀린 초. 그림만 — 밀림 자체는 CcGuard 끌림 칸. 매 틱 다시 부르지 않으면 곧 끊긴다.
var wind_dir := Vector2.ZERO
var wind_secs := 0.0
var _wind_left := 0.0
var _slip := 0.0
var _lean := Vector2.ZERO  # (기울 각도, 기울 시간) — 그림만, HeroCcReact가 돌풍 시작에 한 번 기울인다


## seconds초 동안 건다 (매 틱 다시 부르면 이어짐). dash_k: 이때 시작하는 내닫기 거리 배 (1 = 그대로).
## lean: (각도, 초) — 그림만 (0 = 기울지 않음).
func hold(push: Vector2, block_walk: bool, dash_k: float, seconds: float, lean := Vector2.ZERO) -> void:
	_left = maxf(seconds, 0.0)
	braced = false
	_push = push
	_block = block_walk
	_dash_k = clampf(dash_k, 0.05, 1.0)
	_lean = lean
	_air = 0.0
	wriggle = 0.0
	air_rise = 1.0


## 튕겨 날아감 (BossFling 27): 매 틱 다시 거는 밀림 + 떠오른 몸. 걷기는 없고 내닫기는 그대로 먹는다 (내달으면 거는 쪽이 푼다).
func fling(push: Vector2, seconds: float, lean: Vector2, lift_px: float) -> void:
	hold(push, true, 1.0, seconds, lean)
	_air = lift_px


## 큰 밀기 (HeroBlast). lean: 밀리는 동안 몸 기울기 (각도, 초) · lift: 몸 그림이 떠오르는 높이(px) — 그림만.
func throw(toward: Vector2, px: float, time: float, slide_px: float, slide_time: float, lean := Vector2.ZERO, lift: float = 0.0, aim := Callable()) -> void:
	_lean_blast = lean
	_lift = lift
	blast.start(toward, px, time, slide_px, slide_time, aim)


## 저절로 나가는 공격(자동 평타·자동 4타)을 seconds초 쉰다 (갈다합 숨죽이기). 손으로 치는 것은 그대로. 매 틱 다시 부르면 이어진다.
func hush(seconds: float) -> void:
	_hush = maxf(_hush, seconds)


func hushed() -> bool:
	return _hush > 0.0 or locked()


## 손을 못 쓰게 붙든다 (매 틱 다시 부르면 이어지고, 부를 이가 없으면 keep초 뒤 저절로 풀린다 — BossDebuffData.lock_keep).
func lock(vel: Vector2, keep: float) -> void:
	_lock = keep
	carry = vel


func unlock() -> void:
	_lock = 0.0
	carry = Vector2.ZERO


func locked() -> bool:
	return _lock > 0.0


## 붙들린 동안의 손짓 한 번. 붙들려 있으면 true (부른 쪽은 하려던 것을 그만둔다).
func struggle() -> bool:
	if not locked():
		return false
	struggles += 1
	return true


## 바람에 밀리는 중 (seconds초 안에 다시 부르면 이어짐). 치거나 내닫으면 처음부터 다시 센다 (Player.is_swinging·is_dashing, HeroCcReact).
func blow(dir: Vector2, seconds: float) -> void:
	wind_dir = dir
	_wind_left = seconds


func calm() -> void:
	wind_dir = Vector2.ZERO
	wind_secs = 0.0
	_wind_left = 0.0


func slip(seconds: float, stop_time: float) -> void:
	_slip = seconds
	slip_time = stop_time


func slipping() -> bool:
	return _slip > 0.0


func tick(delta: float) -> void:
	_hush = maxf(_hush - delta, 0.0)
	_lock = maxf(_lock - delta, 0.0)
	_slip = maxf(_slip - delta, 0.0)
	if _wind_left > 0.0:
		_wind_left -= delta
		wind_secs += delta
		if _wind_left <= 0.0:
			calm()
	blast.tick(delta)
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		_drop()


## 다 풀기 (창 닫힘·사슬 끊김·구역 넘기).
func reset() -> void:
	blast.stop()
	_hush = 0.0
	_slip = 0.0
	calm()
	unlock()
	_drop()


func _drop() -> void:
	_left = 0.0
	_push = Vector2.ZERO
	_block = false
	_dash_k = 1.0
	_lean = Vector2.ZERO
	_air = 0.0


func active() -> bool:
	return _left > 0.0


func walk_blocked() -> bool:
	return _left > 0.0 and _block


func drift() -> Vector2:
	return _push if _left > 0.0 else Vector2.ZERO


## 걸려 있는 동안 몸 기울기 (각도, 초). 아니면 0. 큰 밀기가 돌풍보다 먼저.
func lean() -> Vector2:
	if blast.phase == HeroBlast.Phase.PUSH:
		return _lean_blast
	return _lean if _left > 0.0 else Vector2.ZERO


## 기우는 쪽 · 떠오르는 높이 (HeroCcReact).
func lean_dir() -> Vector2:
	return blast.dir if blast.phase == HeroBlast.Phase.PUSH else drift()


func lift() -> float:
	return _lift if blast.phase == HeroBlast.Phase.PUSH else (_air if _left > 0.0 else 0.0)


func dash_mult() -> float:
	return _dash_k if _left > 0.0 else 1.0
