class_name MountStride
extends RefCounted
## 적의 걸음 재생을 디딘 발에 맞춤 — 기마부터, 이어 디딘 발 보폭을 잰 모든 적 (12-14 사용자 "기마병들 아직도 그냥 말발굽이랑 이동이 안맞아" = 발이 미끄러진다). 그림만, 이동·판정 그대로.
## 보폭은 '디딘 발이 몸 뒤로 밀리는 빠르기 × 칸 수'(StrideTable.contact_stride, tools/art/measure_stride.py)로 — 달리기·질주처럼 발이
## 뜨는 동작도 맞는다 (예전 합 방식은 한 바퀴에 디딘 한 쌍만 세어 달리기 보폭을 절반 아래로 쟀다).
## 돌진(트윈이 몸을 옮겨 velocity가 0)·예고 달림은 몸이 실제 간 거리로 매 갱신 맞춘다 (moved_speed).
## 미끄러짐 비율 = 화면 이동 ÷ 발 이동 (slip, 1 = 발이 땅에 붙음). 시험: test_mount_stride.

const MOVED := &"mount_moved"
const CHARGE := &"mount_charge"


static func is_mount(e: Enemy) -> bool:
	return e != null and e.data != null and EnemyMotionData.get_default().mount_ids.has(String(e.data.id))


## 디딘 발 보폭으로 맞추는 적: 기마 + 디딘 발 보폭을 잰 시트의 모든 적 (12-14 사용자 "중장·정예들도 미끄러지는 경우가 있으니 전반적으로",
## 예전 합 방식은 걷기도 0.3~0.7배로 짧게 재서 발이 몸보다 빨랐다).
static func tracks(e: Enemy) -> bool:
	return e != null and e.data != null and e.data.sprite_sheet != null and (is_mount(e) or stride_cell(e) > 0.0)


## 이 적의 run 한 바퀴 보폭 (칸 px, 디딘 발 방식). 못 잰 시트(좌우가 안 맞음 — fg_rider처럼 발굽이 거의 안 움직이는 그림)는 0 →
## EnemyMotion.run_rate가 예전 방식으로 (돌진 중에도 실제 간 빠르기는 쓴다).
static func stride_cell(e: Enemy) -> float:
	return StrideTable.get_default().contact_of(e.data.sprite_sheet)


## 그림 칸이 한 화면 갱신(60Hz)에 반 바퀴를 넘으면 거꾸로 도는 듯 보인다 (수레바퀴): 그 아래까지만 빨리.
static func rate_cap(sheet: SpriteSheetSet) -> float:
	var i := sheet.anim_names.find("run")
	if i < 0 or i >= sheet.fps.size() or sheet.fps[i] <= 0.0:
		return EnemyMotionData.get_default().rate_max
	return 30.0 * float(sheet.frame_count("run")) / sheet.fps[i] * EnemyMotionData.get_default().mount_cap_share


## 발이 땅에 붙는 재생 배율 (순수, 한계 없음): 빠르기 × 한 바퀴 초 ÷ 세상 보폭. 보폭을 모르면 0.
static func fit(sheet: SpriteSheetSet, stride: float, world_scale: float, speed: float) -> float:
	var loop := EnemyMotion.loop_sec(sheet, "run")
	if stride <= 0.0 or loop <= 0.0 or world_scale <= 0.0:
		return 0.0
	return speed * loop / (stride * world_scale)


## fit을 [mount_rate_min, rate_cap]으로. 보폭을 모르면 0.
static func rate(sheet: SpriteSheetSet, stride: float, world_scale: float, speed: float) -> float:
	var f := fit(sheet, stride, world_scale, speed)
	return clampf(f, EnemyMotionData.get_default().mount_rate_min, rate_cap(sheet)) if f > 0.0 else 0.0


## 이 빠르기면 다리가 못 따라가 뜬 칸으로 뛰어 나가는지 (순수): 상한을 넘고 뜬 칸이 있을 때.
static func leaps(sheet: SpriteSheetSet, stride: float, world_scale: float, speed: float) -> bool:
	return StrideTable.get_default().air_of(sheet) >= 0 and fit(sheet, stride, world_scale, speed) > rate_cap(sheet)


## 미끄러짐 비율 (순수): 화면 이동 ÷ 발 이동. 1 = 붙음, >1 = 몸이 발보다 빠름(미끄러짐), <1 = 제자리 뜀.
static func slip(sheet: SpriteSheetSet, stride: float, world_scale: float, speed: float, play_rate: float) -> float:
	var loop := EnemyMotion.loop_sec(sheet, "run")
	var foot := play_rate / maxf(loop, 0.0001) * stride * world_scale
	return speed / maxf(foot, 0.0001)


## 지난 그림 갱신부터 몸이 실제 간 빠르기 (px/s, 시뮬 시계). 같은 시각에 또 부르면 앞 값.
static func moved_speed(e: Enemy) -> float:
	var now := EnemyAttack.now_sec()
	var prev: Array = e.get_meta(MOVED, [])
	if prev.size() == 3 and now - float(prev[1]) < 0.001:
		return float(prev[2])
	var v := e.velocity.length()
	if prev.size() == 3 and now - float(prev[1]) <= 0.25:
		v = e.global_position.distance_to(prev[0]) / (now - float(prev[1]))
	e.set_meta(MOVED, [e.global_position, now, v])
	return v


## 돌진 트윈의 시작 [출발, 끝, 초] (EnemyActions가 _charge_to 직전에). 맞추는 적(tracks)만 적는다.
## steady > 0이면 그 빠르기로 고르게 달리는 돌진 (ChargeRun).
static func note_charge(e: Enemy, end: Vector2, seconds: float, steady: float = 0.0) -> void:
	if tracks(e):
		e.set_meta(CHARGE, [e.global_position, end, maxf(seconds, 0.01), steady])


## 돌진 중 이번 화면 갱신 동안의 빠르기 (px/s, 트윈 곡선 그대로: 빠르게 나가 줄어듦 QUAD·EASE_OUT). 돌진 중이 아니면 -1.
## 트윈은 물리 걸음 뒤에 몸을 옮기므로 지난 거리로 재면 한 갱신 늦다 (첫 칸 = 가장 빠른 칸을 놓침) → 곡선에서 바로 읽는다.
static func charge_speed(e: Enemy) -> float:
	var c: Array = e.get_meta(CHARGE, [])
	if c.size() != 4 or not e.is_charging():
		return -1.0
	var t := float(c[2])
	if float(c[3]) > 0.0:  # 고르게 달리고 끝에서 미끄러짐
		return float(c[3]) * (1.0 if e.charge_run != null else 0.5)
	var u := clampf((e._charge_tw.get_total_elapsed_time() + e.get_physics_process_delta_time() * 0.5) / t, 0.0, 1.0)
	return ease_out_speed(Vector2(c[0]).distance_to(c[1]), t, u)


## 거리 dist를 t초에 QUAD·EASE_OUT으로 갈 때 u(0~1) 자리의 빠르기 (순수): 자리 = 1 − (1 − u)², 빠르기 = 2·dist/t·(1 − u).
static func ease_out_speed(dist: float, t: float, u: float) -> float:
	return 2.0 * dist / maxf(t, 0.0001) * (1.0 - clampf(u, 0.0, 1.0))


## 공격 중 run 그림 (EnemySprite.update): 몸이 실제 움직이면 재생을 거기에 맞추고, 다리가 못 따라갈 만큼 빠른 돌진 첫머리는
## 뜬 칸으로 뛰어 나가고(디딘 발이 없으니 미끄러짐 없음), 서 있으면(예고·회복) 달리던 자세로 멈춤 (제자리 뜀 없게).
static func busy_apply(e: Enemy) -> void:
	var v := charge_speed(e)
	if v < 0.0:
		v = moved_speed(e)
	if v <= EnemyMotionData.get_default().idle_below:
		e.sprite.speed_scale = 0.0
		return
	var sheet := e.data.sprite_sheet
	if leaps(sheet, stride_cell(e), e.data.sprite_scale * EnemySprite.look(e), v):
		e.sprite.speed_scale = 0.0
		e.sprite.frame = StrideTable.get_default().air_of(sheet)
		return
	e.sprite.speed_scale = EnemyMotion.run_rate(e, v)
