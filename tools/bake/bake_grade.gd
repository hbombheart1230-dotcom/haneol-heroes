class_name BakeGrade
extends RefCounted
## 전장 굽기 모양 (tools/bake/grades/<전장>.json)을 굽기 작업에 깐다 — 순수 로직 (bake_sprites.gd가 부른다).
## 작업 json에 "grade": "myeongnyang"이 있으면 묶음의 light·recolor·ink·target_value를 바탕으로 깔고
## 작업에 적힌 값으로 그 위를 덮는다 (작업 값이 이긴다). "grade"가 없으면 작업 그대로 (지금 굽기와 같음).
## 안: build/preview/v05/bake_grade/plan.md (2026-12-01 밤샘 6번).

const DIR := "res://tools/bake/grades"
const SECTIONS := ["light", "recolor", "ink"]
## 굽고 나서 재는 값의 목표 (plan.md "검사").
const VALUE_MIN := 0.42
const VALUE_MAX := 0.50
const SAT_MAX := 0.35
const RED_MAX := 0.02
## 밝기 맞추기 한 번에 빛 세기를 고치는 폭.
const K_MIN := 0.5
const K_MAX := 2.2


## 묶음 파일 읽기 (없거나 깨지면 빈 사전 + 알림).
static func load_grade(grade_name: String) -> Dictionary:
	var path := "%s/%s.json" % [DIR, grade_name]
	if not FileAccess.file_exists(path):
		push_error("굽기 모양 없음: " + path)
		return {}
	var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not g is Dictionary:
		push_error("굽기 모양 못 읽음: " + path)
		return {}
	return g


## 작업에 묶음을 깐 새 작업 (원래 작업은 안 바꾼다).
static func apply(job: Dictionary, grade: Dictionary) -> Dictionary:
	var out := job.duplicate(true)
	if grade.is_empty():
		return out
	for sec in SECTIONS:
		if not grade.has(sec):
			continue
		var merged: Dictionary = (grade[sec] as Dictionary).duplicate(true)
		merged.merge(job.get(sec, {}), true)
		out[sec] = merged
	if grade.has("ink") and not job.has("style"):
		out["style"] = "ink"
	if grade.has("target_value") and not job.has("target_value"):
		out["target_value"] = grade["target_value"]
	return out


## 작업의 "grade" 이름을 읽어 깐다 (bake_sprites 입구).
static func resolve(job: Dictionary) -> Dictionary:
	if not job.has("grade"):
		return job
	return apply(job, load_grade(str(job["grade"])))


## 밝기 맞추기: 지금 밝기 → 빛 세기에 곱할 값 (밝기 0이면 1).
static func exposure_k(target: float, now: float) -> float:
	if now <= 0.01:
		return 1.0
	return clampf(target / now, K_MIN, K_MAX)


## 불투명 화소의 평균 밝기·채도와 빨강 몫 (grade_texture_stats.py의 stats와 같은 정의).
static func stats(img: Image, stride: int = 2) -> Dictionary:
	var v_sum := 0.0
	var s_sum := 0.0
	var red := 0
	var n := 0
	for y in range(0, img.get_height(), stride):
		for x in range(0, img.get_width(), stride):
			var c := img.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			v_sum += c.v
			s_sum += c.s
			if c.r - maxf(c.g, c.b) > 0.12 and c.s > 0.35:
				red += 1
			n += 1
	var m := maxf(n, 1)
	return {"value": v_sum / m, "sat": s_sum / m, "red": red / m, "pixels": n}


## 검사에서 벗어난 것 (빈 배열이면 통과).
static func problems(st: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if st["value"] < VALUE_MIN or st["value"] > VALUE_MAX:
		out.append("밝기 %.2f (목표 %.2f~%.2f)" % [st["value"], VALUE_MIN, VALUE_MAX])
	if st["sat"] > SAT_MAX:
		out.append("채도 %.2f (목표 %.2f 이하)" % [st["sat"], SAT_MAX])
	if st["red"] > RED_MAX:
		out.append("빨강 몫 %.1f%% (목표 %.0f%% 이하)" % [st["red"] * 100.0, RED_MAX * 100.0])
	return out
