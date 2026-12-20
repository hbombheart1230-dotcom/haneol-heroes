class_name EnemyMotion
extends RefCounted
## 적 몸 움직임 생기 (EnemyMotionData, 그림만): 걸음 재생을 실제 이동에 맞춤 · 몸 돌림 무게 · 무리 박자 흩기.
## EnemySprite.update가 부른다. 계산 부분은 노드 없이 시험한다.

const FACE := &"motion_face"


## 달리기 한 바퀴 거리 ÷ 몸 높이(ratio)를 [lo, hi] 띠로 옮기는 재생 배율 (띠 안이면 1).
static func stride_fix(ratio: float, d: EnemyMotionData) -> float:
	if ratio <= 0.0:
		return 1.0
	return ratio / clampf(ratio, d.stride_lo, d.stride_hi)


## 그림 한 바퀴 초 (칸 수 ÷ fps). 모르면 0.
static func loop_sec(sheet: SpriteSheetSet, anim: String) -> float:
	var i := sheet.anim_names.find(anim)
	if i < 0 or i >= sheet.fps.size() or sheet.fps[i] <= 0.0:
		return 0.0
	return float(sheet.frame_count(anim)) / sheet.fps[i]


## 걷기 재생 배율: 지금 빠르기 몫 (EnemySprite.walk_rate) × 이 적의 미끄럼 고침 × 적마다 조금 다름.
static func run_rate(e: Enemy, speed: float) -> float:
	var d := EnemyMotionData.get_default()
	var base := EnemySprite.walk_rate(speed, e.data.move_speed)
	if not d.enabled:
		return base
	var sheet := e.data.sprite_sheet
	if MountStride.tracks(e):  # 기마·디딘 발 보폭을 잰 적 (12-14 '말발굽이랑 이동이 안 맞아', '중장·정예도'): 디딘 발 빠르기로 잰 보폭에 딱 맞춤
		var m := MountStride.rate(sheet, MountStride.stride_cell(e), e.data.sprite_scale * EnemySprite.look(e), speed)
		if m > 0.0:
			return m
	var stride := StrideTable.get_default().stride_of(sheet)
	var ri := sheet.anim_names.find("run")
	var cell := float(sheet.cell_size(ri)) if ri >= 0 else float(sheet.frame_size)
	if stride >= cell * d.stride_min_share and stride <= cell * d.stride_max_share:  # 잰 보폭: 발이 땅에 붙게 (실제 빠르기 ÷ 세상 보폭 × 한 바퀴 초)
		var world := stride * e.data.sprite_scale * EnemySprite.look(e)
		return clampf(speed * loop_sec(sheet, "run") / maxf(world, 1.0), d.rate_min, d.rate_max)  # 빠르기 흩기 없음: 발이 땅에 붙게 (박자 흩기는 시작 칸으로만, 독립 검토 12-13)
	var body := float(sheet.frame_size) * e.data.sprite_scale * EnemySprite.look(e) * d.body_fill
	var ratio := e.data.move_speed * loop_sec(sheet, "run") / maxf(body, 1.0)
	return clampf(base * stride_fix(ratio, d) * jitter(e, d), d.rate_min, d.rate_max)


## 무리의 우두머리 (정예·중간 우두머리): 반 박자 엇갈려 느리게.
static func leader(e: Enemy) -> bool:
	return e.data != null and (e.data.is_elite or e.data.boss_feel != null) and not e.data.is_boss


## 박자 무리 번호 0..n-1 (같은 적이면 늘 같다).
static func group(e: Enemy, d: EnemyMotionData) -> int:
	return int(e._seed_id() / 3) % maxi(d.rhythm_groups, 1)  # 버릇 씨앗 (시뮬 = 나온 차례, 12-20 결정성)


## 적의 재생 배율: 박자 무리마다 -rate_jitter·0·+rate_jitter, 우두머리는 leader_rate.
static func jitter(e: Enemy, d: EnemyMotionData) -> float:
	if not d.desync:
		return 1.0
	if leader(e):
		return d.leader_rate
	var n := maxi(d.rhythm_groups, 1)
	return 1.0 + d.rate_jitter * (float(group(e, d)) / maxf(n - 1, 1) * 2.0 - 1.0) if n > 1 else 1.0


## 보는 쪽을 want 쪽으로 상한만큼만 돌린다 (from이 없으면 바로).
static func turn_toward(from: Vector2, want: Vector2, max_rad: float) -> Vector2:
	if want.length_squared() < 0.0001:
		return from
	if from.length_squared() < 0.0001:
		return want.normalized()
	var step := clampf(from.angle_to(want), -max_rad, max_rad)
	return from.normalized().rotated(step)


## 몸 돌림 무게를 얹은 보는 쪽 (EnemySprite.update의 face). 꺼져 있으면 그대로.
static func face(e: Enemy, want: Vector2, busy: bool) -> Vector2:
	var d := EnemyMotionData.get_default()
	if not d.enabled or want.length_squared() < 0.0001:
		return want
	var now := EnemyAttack.now_sec()
	var prev: Array = e.get_meta(FACE, [])
	var from: Vector2 = prev[0] if prev.size() == 2 else Vector2.ZERO
	var dt := clampf(now - float(prev[1]), 0.0, 0.1) if prev.size() == 2 else 0.0
	var out := turn_toward(from, want, deg_to_rad(d.busy_turn_rate_deg if busy else d.turn_rate_deg) * dt)
	e.set_meta(FACE, [out, now])
	return out


## 그림 방향 번호 (경계 끈끈함).
static func dir_of(e: Enemy, face_v: Vector2) -> int:
	var d := EnemyMotionData.get_default()
	var sheet := e.data.sprite_sheet
	if not d.enabled:
		return sheet.dir_index(face_v)
	return sheet.dir_index_sticky(face_v, e.sprite_dir if e.sprite_dir >= 0 else -1, d.sticky_deg)


## 되풀이 그림(걷기·쉬기)을 새로 틀 때 적마다 다른 칸에서 시작 (같이 나온 무리가 발맞춰 걷지 않게).
static func start_frame(e: Enemy, anim: String) -> void:
	var d := EnemyMotionData.get_default()
	var sheet := e.data.sprite_sheet
	if not d.enabled or not d.desync or not sheet.is_loop(anim) or e.sprite == null:
		return
	var n := sheet.frame_count(anim)
	if n > 1:  # 박자 무리마다 한 바퀴의 1/n씩, 우두머리는 반 바퀴 엇갈림
		var k := 0.5 if leader(e) else float(group(e, d)) / float(maxi(d.rhythm_groups, 1))
		e.sprite.frame = int(k * n) % n


## 밀린 뒤 다시 서기 [눌림 Vector2, 기울기 rad]: 밀림 빠르기에 비례 (상태 없이 밀림이 잦아들면 저절로 선다).
const REST_RECOVER := [Vector2.ONE, 0.0]  ## 밀림 없음 (읽기 전용)


static func recover_pose(e: Enemy) -> Array:
	var d := EnemyMotionData.get_default()
	var kb := e.knockback
	if not d.enabled or kb.length_squared() < 400.0:
		return REST_RECOVER
	var k := clampf(kb.length() / maxf(d.recover_full_speed, 1.0), 0.0, 1.0)
	k = k * (2.0 - k)  # 빨리 젖히고 천천히 선다
	var side := -signf(kb.x) if absf(kb.x) > 1.0 else 0.0
	return [Vector2(1.0 + d.recover_crouch * 0.5 * k, 1.0 - d.recover_crouch * k), deg_to_rad(d.recover_tilt_deg) * side * k]
