class_name StageLookFx
extends RefCounted
## 기술 모습 3·4단계 모양 (SkillStageLook): 본 그림이 터질 때 고른 안의 그림을 둘레에 얹는다.
## Feedback.vfx_burst가 부른다. Feedback이 없으면 아무 일도 안 함 → 테스트 안전 (자리 계산은 plan으로 따로 잰다).
## 얹는 그림은 단계 0으로 터뜨린다: 크기는 판정 반경 배수로 정하고, 겹·빛이 단계로 또 커지지 않게.

## 그림(StageAccent)마다 마지막으로 터진 시각(초, 실제 시간) — min_gap.
static var _last := {}


## 얹을 그림 목록 (순수): [{vfx, pos, dir, fit, delay, accent}]. 단계·안이 안 맞으면 빈 배열.
static func plan(look: SkillStageLook, stage: int, pos: Vector2, dir: Vector2, fit_radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if look == null:
		return out
	var r := fit_radius if fit_radius > 0.0 else look.base_radius
	for acc in look.active(stage):
		for i in acc.points.size():
			var pt := acc.points[i]
			var d := dir
			if acc.dir_mode == StageAccent.Dir.OUT and pt.length_squared() > 0.0001:
				d = pt.normalized()
			out.append({"vfx": acc.vfx, "pos": pos + pt * r, "dir": d, "fit": r * acc.size_k,
				"delay": acc.delay + acc.step * i, "accent": acc})
	return out


## 본 그림 d가 pos에서 터졌다 (level = 기술 모습 단계 값, SkillDef.vfx_level).
static func play(d: SkillVfxData, pos: Vector2, dir: Vector2, level: int, fit_radius: float) -> void:
	var f := Feedback.instance
	if f == null or d == null or d.stage_look == null or not d.growth or d.stage_look.pick == SkillStageLook.Pick.OFF:
		return
	var stage := SkillGrowthData.get_default().stage_of(level)
	var now := Time.get_ticks_msec() / 1000.0
	var fresh := {}
	for it in plan(d.stage_look, stage, pos, dir, fit_radius):
		var acc: StageAccent = it["accent"]
		var key := acc.get_instance_id()
		if not fresh.has(key):  # 그림마다 한 번 정한다 (자리 여럿이 함께 나오거나 함께 빠짐)
			fresh[key] = acc.min_gap <= 0.0 or now - float(_last.get(key, -INF)) >= acc.min_gap
			if fresh[key]:
				_last[key] = now
		if not fresh[key]:
			continue
		var v: SkillVfxData = it["vfx"]
		if v.stage_look != null:
			continue  # 얹는 그림이 또 얹지 않게 (데이터 실수 막기)
		var at: Vector2 = it["pos"]
		var to: Vector2 = it["dir"]
		var fit: float = it["fit"]
		var go := func() -> void: Feedback.vfx_burst(v, at, to, 0, fit)
		if float(it["delay"]) <= 0.0:
			go.call()
		else:
			f.get_tree().create_timer(float(it["delay"]), false).timeout.connect(go)
