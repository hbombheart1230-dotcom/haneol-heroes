class_name StarShower
extends RefCounted
## 세종 성좌진 · 별자리 유성우 (ConstellationSkill.shower): 별자리의 별이 박힐 때마다 그 별 위로 유성이 떨어져 터지고,
## 다 모았으면 마지막 별(겨눈 적)에 큰 별이 한 번 더 떨어진다. 판정·그림·소리·흔들림은 모두 스킬 데이터 값.
## 유성 하나는 별자리 하나에서 적마다 한 번만 맞힌다 (큰 별은 따로 한 번).

var skill: ConstellationSkill
var ctx: SkillContext
## 떨어질 것들: {at, left, core, i, fx(FxLayer 그림 기록)}.
var _falls: Array[Dictionary] = []
## 별비 작은 별 닿음 (그림만): {at, left}.
var _drops: Array[Dictionary] = []
var _struck := {}
## 모은 만큼 유성 반경 배율 (shower_min_radius_mult ~ 1).
var radius_mult := 1.0
## 유성 한 별 피해 배율 (모은 마디, ConstellationSkill.shower_mult_for).
var damage_mult := 1.0
## 모으기 칸의 별비 [크기, 굵기] 배율 (그림만, 큰 별은 그대로).
var look := Vector2.ONE


func _init(p_skill: ConstellationSkill, p_ctx: SkillContext, charge: float = 1.0) -> void:
	skill = p_skill
	ctx = p_ctx
	radius_mult = lerpf(p_skill.shower_min_radius_mult, 1.0, clampf(charge, 0.0, 1.0))
	damage_mult = p_skill.shower_mult_for(charge)
	if not p_skill.rain_by_stage.is_empty() and p_skill.charge_scaling:
		look = p_skill.rain_by_stage[mini(p_skill.charge_scaling.stage_of(charge), p_skill.rain_by_stage.size() - 1)]


## 별 i가 박힌 자리 위로 유성 하나 (fall_delay초 뒤 떨어짐).
func add_star(at: Vector2, i: int) -> void:
	_queue(at, skill.fall_delay, false, i)


## 마지막 별 위로 큰 별 (core_delay초 뒤, 앞 유성들보다 늦게).
func add_core(at: Vector2) -> void:
	_queue(at, skill.fall_delay + skill.core_delay, true, 0)


## '거의' 마디의 작은 큰 별 (그림·소리만, 피해 없음): 마지막 별 위로 scale 크기로 떨어져 별빛과 첫 큰 별 소리.
func add_core_visual(at: Vector2, scale: float) -> void:
	if ctx.fx == null or skill.rain_art == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var d := skill.fall_delay + skill.core_delay
	var cs := skill.rain_size() * skill.core_fall_scale * scale
	var head := at - Vector2(0, cs * skill.rain_head_k)
	ctx.fx.add_fall(skill.rain_art, head - Vector2(0, skill.rain_height * skill.core_fall_scale * scale), head, d, cs, 90.0, skill.rain_color)
	var v := skill.shower_vfx
	var r := skill.splash_radius * skill.core_radius_mult * scale
	var sfx := skill.core_sfx[0] if not skill.core_sfx.is_empty() else &""
	_tail_timers.append(TickDelay.after(ctx.player.get_parent(), d, func() -> void:
		if v:
			StarRayFx.burst(at, r, 0.0, not StarForms.finished(skill))  # 코드 붓 빛살·별 부스러기 (12-20)
		if sfx != &"" and Feedback.instance:
			Feedback.instance.play(sfx, 0.0, 1.2)))


func _queue(at: Vector2, delay: float, core: bool, i: int) -> void:
	var scale := skill.core_fall_scale if core else 1.0
	var rec := {}
	var recs: Array[Dictionary] = []
	var n := skill.rain_count()
	if ctx.fx and skill.rain_art and n > 0:  # 별비: 작은 별 여럿이 위에서 수직으로, 터짐 반경 안에 나눠 (그림만)
		if core:  # 큰 별도 수직으로 크게 (유성처럼 비스듬히 날아오지 않게)
			var cs := skill.rain_size() * scale
			var head := at - Vector2(0, cs * skill.rain_head_k)  # 별 머리가 at에 닿게
			rec = ctx.fx.add_fall(skill.rain_art, head - Vector2(0, skill.rain_height * scale), head, delay, cs, 90.0, skill.rain_color)
		else:
			var spread := skill.splash_radius * radius_mult * skill.rain_scatter
			for k in n:
				var off := Vector2.from_angle(VfxRng.f() * TAU) * spread * sqrt(VfxRng.f()) * Vector2(1.0, 0.6)  # 바닥 원근
				var d := delay * VfxRng.range_f(clampf(skill.rain_early, 0.0, 1.0), 1.0)  # 맞는 때보다 늦지 않게 (끝남을 미루지 않음)
				var to := at + off
				var sz := skill.rain_size() * look.x * VfxRng.range_f(0.8, 1.15)
				var head := to - Vector2(0, sz * skill.rain_head_k)  # 별 머리가 to에 닿게
				recs.append(ctx.fx.add_fall(skill.rain_art, head - Vector2(0, skill.rain_height), head, d, sz, 90.0, skill.rain_color, look.y))
				_drops.append({"at": to, "left": d})
			_tail(at, delay, spread, n, recs)
	elif ctx.fx and skill.fall_art:  # 하늘에서 내려오는 그림 (떨어지는 시간 = 기다리는 시간)
		rec = ctx.fx.add_fall(skill.fall_art, at + skill.fall_from * scale, at, delay, skill.fall_size * scale, skill.fall_angle_deg)
	if not rec.is_empty():
		recs.append(rec)
	_falls.append({"at": at, "left": delay, "core": core, "i": i, "fx": recs})


## 꼬리 별빛 예약 (그만두면 지움).
var _tail_timers: Array[Node] = []


## 꼬리 별비 (rain_linger > 0): 맞는 때 뒤로 더 내린다. 그림·닿은 별빛만 (끝남·피해에 안 묶임: 틱 지연). 반환: 넣은 수 (시험).
func _tail(at: Vector2, delay: float, spread: float, n: int, recs: Array[Dictionary]) -> int:
	if skill.rain_linger <= 0.0 or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()
	var m := roundi(n * skill.rain_tail_k)
	for k in m:
		var off := Vector2.from_angle(VfxRng.f() * TAU) * spread * sqrt(VfxRng.f()) * Vector2(1.0, 0.6)
		var d := delay + skill.rain_linger * (float(k + 1) / m) * VfxRng.range_f(0.7, 1.0)
		var to := at + off
		var sz := skill.rain_size() * look.x * VfxRng.range_f(0.7, 1.0)
		var head := to - Vector2(0, sz * skill.rain_head_k)
		recs.append(ctx.fx.add_fall(skill.rain_art, head - Vector2(0, skill.rain_height), head, d, sz, 90.0, skill.rain_color, look.y))  # 그만두면 같이 지움
		if skill.rain_land_vfx:
			var v := skill.rain_land_vfx
			var lv := skill.vfx_level
			var td := TickDelay.after(host, d, func() -> void: Feedback.vfx_burst(v, to, Vector2.UP, lv))
			if td:
				_tail_timers.append(td)
	return m


func done() -> bool:
	return _falls.is_empty() and _drops.is_empty()


## 떨어질 것을 모두 지운다, 하늘의 그림도 (구역 넘기·쓰러짐).
func cancel() -> void:
	if ctx.fx and is_instance_valid(ctx.fx):
		for f in _falls:
			for r: Dictionary in f["fx"]:
				if not r.is_empty():
					ctx.fx.drop(r)
	_falls.clear()
	_drops.clear()
	for t in _tail_timers:
		if is_instance_valid(t):
			t.queue_free()
	_tail_timers.clear()


## 큰 별이 남아 있는지 (시험용).
func has_core() -> bool:
	return _falls.any(func(f: Dictionary) -> bool: return bool(f["core"]))


## 시간이 흐른 만큼 떨어진 것을 터뜨린다. 맞은 적 수.
func tick(delta: float) -> int:
	var hits := 0
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		cancel()  # 영웅이 쓰러지면 남은 유성은 치지 않는다
		return 0
	for dp in _drops.duplicate():  # 작은 별 닿은 자리마다 별빛 (그림만, 피해 없음)
		dp["left"] = float(dp["left"]) - delta
		if float(dp["left"]) <= 0.0:
			if skill.rain_land_vfx:
				Feedback.vfx_burst(skill.rain_land_vfx, dp["at"], Vector2.UP, skill.vfx_level)
			_drops.erase(dp)
	for f in _falls.duplicate():
		f["left"] = float(f["left"]) - delta
		if float(f["left"]) <= 0.0:
			hits += _land(f["at"], bool(f["core"]), int(f["i"]))
			_falls.erase(f)
	return hits


func _land(at: Vector2, core: bool, i: int) -> int:
	var r := skill.splash_radius * (skill.core_radius_mult if core else radius_mult)
	var dmg := roundi(skill.damage * (skill.core_damage_mult if core else damage_mult))
	var n := 0
	for en in ctx.enemies_in_radius(at, r):
		var id := en.get_instance_id()
		if not core and _struck.has(id):
			continue
		if ctx.hit(en, roundi(dmg * StarForms.boss_k(skill, en)), false):  # 멈춤은 큰 별의 core_stop 한 번만 (적마다 멈춤이 겹치지 않게)
			n += 1
			if not core:
				_struck[id] = true
	var burst := skill.rain_hit_vfx if skill.rain_hit_vfx and not core and skill.rain_count() > 0 else skill.shower_vfx
	if burst:
		StarRayFx.burst(at, r + skill.star_burst_edge_px, 0.0, not StarForms.finished(skill))  # 코드 붓 빛살·별 부스러기 (12-20 '성좌진 코드 빛살' 새로로 접음)
	if skill.shower_ring_time > 0.0 and ctx.fx and is_instance_valid(ctx.fx):
		ctx.fx.add_ring(at, r, skill.shower_ring_time * (1.5 if core else 1.0), skill.shower_ring_color)
	if Feedback.instance:
		if core:
			for k in skill.core_sfx:
				Feedback.instance.play(k, 0.0)
		elif skill.star_sfx != &"":
			Feedback.instance.play(skill.star_sfx, 0.0, skill.star_pitch + skill.star_pitch_step * i)  # 별마다 한 음씩 높게
	ctx.shake(skill.core_shake if core else skill.star_shake)
	if core and skill.core_stop > 0.0:
		ctx.hit_stop(skill.core_stop)
	return n
