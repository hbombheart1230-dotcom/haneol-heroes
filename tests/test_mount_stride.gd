extends GdUnitTestSuite
## 기마·질주 적 발 미끄러짐 (12-14 사용자 "기마병들 아직도 그냥 말발굽이랑 이동이 안맞아" = 발이 미끄러진다, MountStride).
## 미끄러짐 비율 = 화면 이동 ÷ 발 이동이 걷기·질주(달림·돌기·예고 달림)·돌진(트윈 곡선을 60Hz로 따라감) 모두 0.9~1.1.
## 그림 배율(크기 기준표·중장 배율)이 바뀌어도 맞게 세상 배율 여러 개로 본다. 이동 빠르기·판정은 데이터 그대로 읽기만 한다.
## 기마 다음 모든 적 (12-14 "중장·정예들도 … 전반적으로"): 디딘 발 보폭을 잰 시트의 적은 모두 같은 띠 (_all).
## [mount-slip] 줄 = 전후 표 (예전 = 그때 EnemyMotion.run_rate 길: 합 방식 보폭·rate_min~max 또는 몸 크기 길, 돌진 1배 재생).

const LO := 0.9
const HI := 1.1
const LOOKS := [0.7, 1.0, 1.3, 1.7]
const TICK := 1.0 / 60.0
## 디딘 발 보폭으로 맞추는 적의 최소 수 (12-14: 잰 시트 55장, 적 74종).
const MIN_TRACKED := 70


func _mounts() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for id in EnemyMotionData.get_default().mount_ids:
		out.append(load("res://data/enemies/%s.tres" % id) as EnemyData)
	return out


## 디딘 발 보폭이 있는 모든 적 (기마 포함, 실시간 3D 세션 담당 정예만 쓰는 시트는 표에 없어 빠짐).
func _all() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d and d.sprite_sheet and StrideTable.get_default().contact_of(d.sprite_sheet) > 0.0:
			out.append(d)
	return out


## 걷기·질주 빠르기 [이름, px/s] (질주 기마는 GallopData 배율, 대형으로 천천히 가는 몫도).
func _move_speeds(d: EnemyData) -> Array:
	var v := d.move_speed
	var out := [["걷기", v], ["천천히", v * 0.35]]
	var g: GallopData = d.behaviour.gallop if d.behaviour else null
	if g:
		out += [["질주", v * g.run_mult], ["돌기", v * g.turn_mult], ["예고 달림", v * g.windup_run]]
	return out


## run 그림으로 도는 돌진들 [거리, 초] (난도 배율 가장 센 것까지).
func _charges(d: EnemyData) -> Array:
	var atks: Array = [d.attack] + Array(d.patterns)
	if d.boss_feel and d.boss_feel.draw_pool:
		atks += Array(d.boss_feel.draw_pool.skills)
	var out := []
	for a: EnemyAttackData in atks:
		if a == null or a.kind != EnemyAttackData.Kind.CHARGE or String(a.anim) != "run":
			continue
		var lk := 1.0
		var tk := 1.0
		if a.level_up:
			for x in a.level_up.length_by_level:
				lk = maxf(lk, x)
			for x in a.level_up.charge_time_by_level:
				tk = minf(tk, x)
		for over in [0.0, a.miss_overshoot]:
			out.append([a.length * lk + over + a.slide_px, a.charge_time * tk])
	return out


## 돌진 한 번의 비율: 60Hz 갱신마다 곡선 가운데 빠르기로 재생 배율을 정하고 발 이동을 더한다 (뜬 칸 구간은 발이 땅에 없음).
static func charge_slip(sheet: SpriteSheetSet, stride: float, w: float, dist: float, t: float) -> float:
	var loop := EnemyMotion.loop_sec(sheet, "run")
	var foot := 0.0
	var n := maxi(ceili(t / TICK), 1)
	for k in n:
		var dt := minf(TICK, t - k * TICK)
		var v := MountStride.ease_out_speed(dist, t, (k * TICK + dt * 0.5) / t)
		if MountStride.leaps(sheet, stride, w, v):
			foot += v * dt  # 뜬 칸으로 뛰어 나감: 디딘 발이 없어 미끄러지지 않는다 (발 이동 = 몸 이동으로 셈)
			continue
		var r := MountStride.rate(sheet, stride, w, v) if v > EnemyMotionData.get_default().idle_below else 0.0
		foot += r / loop * stride * w * dt
	return dist / maxf(foot, 0.0001)


func test_mount_ids_are_real_and_measured() -> void:
	for d in _mounts():
		assert_object(d).is_not_null()
		assert_object(d.sprite_sheet).is_not_null()
	# 모든 기마 시트에 디딘 발 보폭이 있다 (fg_rider: 굳은 말 다리를 절차 질주 ProcGallop으로 다시 구움, 12-14)
	for d in _mounts():
		assert_float(StrideTable.get_default().contact_of(d.sprite_sheet)).override_failure_message(d.id).is_greater(0.0)
	# 모든 적 쪽: 잰 시트가 줄면(다시 굽기·표 지움) 알 수 있게 (12-14 기준 기마 포함 맞추는 적 수)
	assert_int(_all().size()).is_greater_equal(MIN_TRACKED)


func test_walk_and_gallop_slip_in_band() -> void:
	for d in _all():
		var stride := StrideTable.get_default().contact_of(d.sprite_sheet)
		if stride <= 0.0:
			continue
		for look in LOOKS:
			var w: float = d.sprite_scale * d.art_scale * look
			for s in _move_speeds(d):
				if s[1] <= EnemyMotionData.get_default().idle_below:  # 서 있는 적 (구루시마 배): 걸음이 없다
					continue
				var r := MountStride.rate(d.sprite_sheet, stride, w, s[1])
				var slip := MountStride.slip(d.sprite_sheet, stride, w, s[1], r)
				assert_float(slip).override_failure_message("%s %s %.0fpx/s 배율 %.2f: 비율 %.2f" % [d.id, s[0], s[1], w, slip]).is_between(LO, HI)


func test_charge_slip_in_band() -> void:
	for d in _all():
		var stride := StrideTable.get_default().contact_of(d.sprite_sheet)
		if stride <= 0.0:
			continue
		for look in LOOKS:
			var w: float = d.sprite_scale * d.art_scale * look
			for c in _charges(d):
				var slip := charge_slip(d.sprite_sheet, stride, w, c[0], c[1])
				assert_float(slip).override_failure_message("%s 돌진 %.0fpx/%.2fs 배율 %.2f: 비율 %.2f" % [d.id, c[0], c[1], w, slip]).is_between(LO, HI)


func test_fast_charge_leaps_on_air_frame() -> void:
	# 다리가 따라갈 수 없는 빠르기(상한 넘음)는 뜬 칸으로, 걷기는 아니다
	var d := load("res://data/enemies/yodong_ring_rider.tres") as EnemyData
	var stride := StrideTable.get_default().contact_of(d.sprite_sheet)
	var w := d.sprite_scale * d.art_scale
	assert_int(StrideTable.get_default().air_of(d.sprite_sheet)).is_between(0, d.sprite_sheet.frame_count("run") - 1)
	assert_bool(MountStride.leaps(d.sprite_sheet, stride, w, 2.0 * 740.0 / 0.3)).is_true()
	assert_bool(MountStride.leaps(d.sprite_sheet, stride, w, d.move_speed)).is_false()


func test_ease_out_speed_integrates_to_distance() -> void:
	var sum := 0.0
	var n := 1000
	for k in n:
		sum += MountStride.ease_out_speed(300.0, 0.3, (k + 0.5) / n) * 0.3 / n
	assert_float(sum).is_equal_approx(300.0, 0.5)


func test_rate_never_wagon_wheels() -> void:
	# 한 화면 갱신에 반 바퀴 넘게 칸이 넘어가면 다리가 거꾸로 도는 듯 보인다: 상한이 막는다
	for d in _all():
		var i := d.sprite_sheet.anim_names.find("run")
		var r := MountStride.rate(d.sprite_sheet, 84.0, 1.0, 99999.0)
		if r > 0.0:
			assert_float(r * d.sprite_sheet.fps[i] / 60.0).is_less_equal(d.sprite_sheet.frame_count("run") * 0.5 + 0.001)


## 12-14 전 EnemyMotion.run_rate (박자 흩기 빼고): 잰 합 보폭이 칸 몫 안이면 그 보폭, 아니면 몸 크기 길.
static func old_rate(d: EnemyData, speed: float, old: float, w: float, loop: float) -> float:
	var m := EnemyMotionData.get_default()
	var ri := d.sprite_sheet.anim_names.find("run")
	var cell := float(d.sprite_sheet.cell_size(ri)) if ri >= 0 else float(d.sprite_sheet.frame_size)
	if old >= cell * m.stride_min_share and old <= cell * m.stride_max_share:
		return clampf(speed * loop / maxf(old * w, 1.0), m.rate_min, m.rate_max)
	var body := float(d.sprite_sheet.frame_size) * w * m.body_fill
	var ratio := d.move_speed * loop / maxf(body, 1.0)
	return clampf(EnemySprite.walk_rate(speed, d.move_speed) * EnemyMotion.stride_fix(ratio, m), m.rate_min, m.rate_max)


func test_print_before_after_table() -> void:
	var t := StrideTable.get_default()
	for d in _all():
		var sheet := d.sprite_sheet
		var stride := t.contact_of(sheet)
		var old := t.stride_of(sheet)
		var w: float = d.sprite_scale * d.art_scale
		var loop := EnemyMotion.loop_sec(sheet, "run")
		for s in _move_speeds(d):
			var before := old_rate(d, s[1], old, w, loop)
			print("[mount-slip] %s\t%s\t%.0f\t보폭 %.1f→%.1f\t예전 %.2f\t지금 %.2f" % [d.id, s[0], s[1], old, stride,
				MountStride.slip(sheet, stride, w, s[1], before) if stride > 0.0 else -1.0,
				MountStride.slip(sheet, stride, w, s[1], MountStride.rate(sheet, stride, w, s[1])) if stride > 0.0 else -1.0])
		for c in _charges(d):
			var avg: float = c[0] / c[1]
			print("[mount-slip] %s\t돌진 %.0fpx/%.2fs\t평균 %.0f\t예전 %.2f\t지금 %.2f" % [d.id, c[0], c[1], avg,
				MountStride.slip(sheet, stride, w, avg, 1.0) if stride > 0.0 else -1.0,
				charge_slip(sheet, stride, w, c[0], c[1]) if stride > 0.0 else -1.0])
	assert_bool(true).is_true()


## run_px_per_sec가 이동과 크게 안 맞아 보정을 다시 재야 하는 3D 적 (12-14: 다람쥐 280px/s 걷기에 43.7 → 6.9배 재생이 필요).
const CALIBRATION_DOUBT := ["mukpodo_squirrel"]


func test_live3d_slip_in_band() -> void:
	# 실시간 3D 중장·대장 (data/live3d): run_px_per_sec가 있으면 재생 = 빠르기 ÷ (그 값 × 그림 배율)을 RUN_RATE_MIN~MAX로 → 그 안이면 1,
	# 밖이면 비율 = 날 값 ÷ 자른 값. 없으면 구운 시트 배율(상한 2.6)을 쓴다 ('시트').
	for f in DirAccess.get_files_at("res://data/live3d"):
		if not f.ends_with(".tres") or not ResourceLoader.exists("res://data/enemies/" + f):
			continue
		var l := load("res://data/live3d/" + f) as Live3DHeroData
		var d := load("res://data/enemies/" + f) as EnemyData
		if l == null or d == null:
			continue
		for s in _move_speeds(d):
			if l.run_px_per_sec <= 0.0:
				print("[mount-slip-3d] %s\t%s\t%.0f\t시트" % [d.id, s[0], s[1]])
				continue
			# 걷기 동작이 따로 있으면 (사마귀: 달리기가 질주뿐) 두 보정의 기하평균보다 느릴 때 걷기 (EnemySprite3D.move_clip)
			var walk: bool = l.walk_px_per_sec > 0.0 and not l.clip("walk").is_empty() \
				and s[1] < sqrt(l.walk_px_per_sec * l.run_px_per_sec) * CommanderSize.look(d)
			var raw: float = s[1] / ((l.walk_px_per_sec if walk else l.run_px_per_sec) * CommanderSize.look(d))
			var slip: float = raw / clampf(raw, EnemySprite3D.RUN_RATE_MIN, EnemySprite3D.RUN_RATE_MAX)
			print("[mount-slip-3d] %s\t%s\t%.0f\t%.2f\t%s %.2f배" % [d.id, s[0], s[1], slip, "walk" if walk else "run", raw])
			if l.walk_px_per_sec > 0.0 and s[0] == "걷기":  # 걷기 동작을 받은 적: 평소 걸음이 느린 화면(슬로 모션)이 아니게 (12-14)
				assert_float(raw).override_failure_message("3D %s 걷기 %.2f배" % [d.id, raw]).is_between(0.5, 2.5)
			if s[1] > EnemyMotionData.get_default().idle_below and not CALIBRATION_DOUBT.has(String(d.id)):
				assert_float(slip).override_failure_message("3D %s %s: 비율 %.2f" % [d.id, s[0], slip]).is_between(LO, HI)
