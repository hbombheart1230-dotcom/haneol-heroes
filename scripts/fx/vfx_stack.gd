class_name VfxStack
extends RefCounted
## 효과 겹 쌓기 터뜨리기 (VfxStackData): 큰 그림과 같은 층(VfxDecals)·같은 자리에 겹마다 제 시차로.
## 겹이 그림이면 burst (그 바닥 자국 포함), 그림 없이 바닥 자국만이면 바닥 층에, 입자(count)가 있으면 기술 입자 층에.
## 시차는 게임 시간 (멈춤·느린 시간에 같이 느려짐 — 맞는 순간 멈춤 안에서 겹이 먼저 다 터져 버리지 않게).


## stack을 터뜨린다. fit = 큰 그림의 칠해진 반지름(px). 층이 사라지면(무대 바뀜) 남은 겹은 버린다.
static func play(stack: VfxStackData, dec: VfxDecals, pos: Vector2, dir: Vector2, fit: float) -> void:
	if stack == null or dec == null or not dec.is_inside_tree():
		return
	for e in stack.plan(fit):
		var delay := float(e["delay"])
		if delay <= 0.0:
			one(e["vfx"], dec, pos, dir, float(e["fit"]))
			continue
		var ref: WeakRef = weakref(dec)
		var v: SkillVfxData = e["vfx"]
		var f := float(e["fit"])
		dec.get_tree().create_timer(delay, false, true).timeout.connect(func() -> void:
			var d := ref.get_ref() as VfxDecals
			if d and d.is_inside_tree():
				one(v, d, pos, dir, f))


## 겹 하나 (지금 바로).
static func one(v: SkillVfxData, dec: VfxDecals, pos: Vector2, dir: Vector2, fit: float) -> void:
	if v == null or dec == null:
		return
	if v.has_decal():
		dec.burst(v, pos, dir, 0, fit)
	elif v.ground_time > 0.0 and dec.ground:
		dec.ground.mark(v, pos, 0, fit * 2.0 / v.ground_size if fit > 0.0 and v.ground_size > 0.0 else 1.0)
	var fb := Feedback.instance
	if v.count > 0 and fb and fb.skill_vfx:
		fb.skill_vfx.burst(v, pos, dir)


## 영웅 기술 그림 (Feedback.vfx_burst): 기술 그림 층(Feedback.decals)에, 반지름 = 판정 맞춤 또는 데이터 크기 × 강화 단계.
static func hero_burst(d: SkillVfxData, pos: Vector2, dir: Vector2, level: int, fit_radius: float) -> void:
	var fb := Feedback.instance
	if d == null or d.stack == null or fb == null or fb.decals == null:
		return
	play(d.stack, fb.decals, pos, dir, VfxDecals.fit_size(d, level, fit_radius) * d.art_fill * 0.5)


## 영웅 띠 기술 (Feedback.vfx_strip_for): 띠 끝(b)에서, 반지름 = 띠 폭의 절반 (폭은 지름, 파도격이 부딪는 자리).
static func hero_strip(d: SkillVfxData, a: Vector2, b: Vector2, width: float) -> void:
	var fb := Feedback.instance
	if d == null or d.stack == null or fb == null or fb.decals == null:
		return
	play(d.stack, fb.decals, b, b - a, (width if width > 0.0 else d.strip_width) * 0.5)
