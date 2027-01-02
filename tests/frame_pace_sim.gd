class_name FramePaceSim
extends RefCounted
## 화면 박자 흉내 (40, docs/research/perf_plan_40.md 4번): 그림을 낸 시각들이 화면에 몇 번씩 보이나.
## 화면은 hz로 바뀌고, 바뀌기 lead 앞까지 들어온 그림 하나를 가져간다 (먼저 온 것부터). 잠은 늘 조금 늦게 깬다.
## 폰이 아니다: 두 방식을 같은 조건에서 견주는 용도. 표: tools/perf/frame_pace_table.gd

const CAP := 60


## paced = FramePace, 아니면 엔진의 max_fps = 60과 같은 규칙 (OS::add_frame_delay).
## 반환: odd = 화면 횟수가 고르지 않은 그림 몫, worst = 가장 나쁜 1초의 그 몫, delay_ms = 낸 뒤 보일 때까지 평균, late = 보이는 간격의 가장 긴 것(화면 횟수).
static func run(paced: bool, real_hz: float, work_ms: float, seed_value: int, seconds: float = 60.0, lead_ms: float = 3.0, told_hz: float = 120.0, spike: float = 0.02) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tick := 1000000.0 / real_hz
	var lead := lead_ms * 1000.0
	var phase := rng.randf() * tick  # 게임이 켜진 때와 화면 박자의 어긋남
	var pace := FramePace.new()
	var per := FramePace.split(told_hz, CAP)
	var now := 0.0
	var target := 0.0
	var ask_at := 0.0
	var shown := -1  # 마지막으로 보인 화면 번호
	var gaps := PackedInt32Array()
	var delay := 0.0
	while now < seconds * 1000000.0:
		if paced and now >= ask_at:  # 1초에 네 번 화면 시각을 새로 안다 (0.1ms 안팎 흔들림)
			ask_at = now + 250000.0
			pace.set_grid(phase + floorf((now - phase) / tick) * tick + rng.randf_range(-100.0, 100.0), told_hz, CAP, lead, 4000.0)
		now += maxf(1000.0, work_ms * 1000.0 * rng.randf_range(0.8, 1.2))
		var us := 0.0
		if paced:
			us = pace.wait(now)
		else:
			target += 1000000 / CAP
			us = maxf(0.0, target - now)
			if us == 0.0:
				target = maxf(target, now - 1000000 / CAP)
		if us > 0.0:  # 잠은 조금 늦게 깬다, 가끔은 크게
			now += us + 60.0 + (rng.randf_range(300.0, 2500.0) if rng.randf() < spike else rng.randf_range(0.0, 60.0))
		var k := maxi(ceili((now + lead - phase) / tick), shown + 1)
		if shown >= 0:
			gaps.append(k - shown)
		shown = k
		delay += phase + k * tick - now
	var odd := 0
	var worst := 0
	var win := 0
	for i in gaps.size():
		var bad := int(gaps[i] != per)
		odd += bad
		win += bad - (int(gaps[i - CAP] != per) if i >= CAP else 0)
		worst = maxi(worst, win)
	return {"odd": float(odd) / gaps.size(), "worst": float(worst) / CAP, "delay_ms": delay / gaps.size() / 1000.0,
		"late": Array(gaps).max(), "frames": gaps.size()}
