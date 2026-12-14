class_name EnemyGait
extends RefCounted
## 적 달리기 몸무게 (12-13 '움직임도 영웅만큼'): 영웅과 같은 MoveBody 셈 — 출발 숙임·멈춤 젖힘·디딤 눌림·걸음 떠오름.
## 그림만 (판정·이동 그대로). 손 입력 대신 '가려는 빠르기'(velocity가 move_speed의 gait_go_ratio 넘음)로 출발·멈춤을 안다.
## 값은 EnemyMotionData.gait·gait_go_ratio (없으면 끔). 걸음 박자 = 지금 run 재생 배율 × 한 바퀴 디딤 수 ÷ 한 바퀴 초 → 구운 발과 맞는다.

const META := &"enemy_gait"
const REST := [Vector2.ONE, 0.0, Vector2.ZERO]  ## 몸무게 없음 (읽기 전용)
const LAST := &"enemy_gait_v"
const FRAME := &"enemy_gait_f"


static func of(e: Enemy) -> MoveBody:
	var d := EnemyMotionData.get_default()
	if not d.enabled or d.gait == null:
		return null
	var b: MoveBody = e.get_meta(META) as MoveBody if e.has_meta(META) else null
	if b == null or b.data != d.gait:  # 자료가 바뀌면 새로 (지난 상태가 남지 않게)
		b = MoveBody.new(d.gait)
		e.set_meta(META, b)
	return b


## 지난 tick 뒤 흐른 물리 시간: 그림 갱신이 걸음을 건너뛰어도 몸무게 시간은 제 속도로 (최대 gait_max_catchup 걸음).
## EnemySprite.update에서만 부른다 (부를 때마다 지난 걸음 표시를 옮긴다). 처음 부르면 한 걸음.
static func elapsed(e: Enemy) -> float:
	var now := Engine.get_physics_frames()
	var last := int(e.get_meta(FRAME, now - 1))
	e.set_meta(FRAME, now)
	return e.get_physics_process_delta_time() * float(clampi(now - last, 1, maxi(EnemyMotionData.get_default().gait_max_catchup, 1)))


## 한 틱 (EnemySprite.update, run 동작일 때만 걸음을 센다). 바쁜(공격·맞음·쓰러짐) 동안은 선 자세로.
static func tick(e: Enemy, delta: float, running: bool) -> void:
	var b := of(e)
	if b == null or e.sprite == null:  # 스프라이트 없는 적(시험·시뮬 몸)은 그림 몸무게 없음
		return
	var top := maxf(e.move_speed, 1.0)
	var go := running and e.velocity.length() > top * EnemyMotionData.get_default().gait_go_ratio
	# 적은 손 뗀 뒤 미끄러짐이 없어 멈추는 틱에 빠르기가 이미 0 → 지난 틱 빠르기로 멈춤 젖힘을 판단
	var vel: Vector2 = e.velocity if go else (e.get_meta(LAST, Vector2.ZERO) as Vector2)
	e.set_meta(LAST, e.velocity if go else Vector2.ZERO)
	var rate := 0.0
	var sec := EnemyMotion.loop_sec(e.data.sprite_sheet, "run")
	if go and sec > 0.0:
		rate = e.sprite.speed_scale * float(b.data.steps_per_cycle) / sec
	b.tick(delta, go, vel, top, rate, false)


## [눌림 Vector2, 기울기 rad, 밀림 Vector2] — 없으면 [1, 0, 0].
static func pose(e: Enemy) -> Array:
	var b: MoveBody = e.get_meta(META) as MoveBody if e.has_meta(META) else null
	if b == null:
		return REST
	return [b.squash(), b.lean(), b.offset()]
