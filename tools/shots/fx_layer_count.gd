class_name FxLayerCount
extends RefCounted
## 한 프레임에 살아 있는 효과 겹 수 (연구 도구, 12-14): '겹' = 큰 그림 한 장·띠 하나·바닥 자국 하나·조각 묶음 하나·입자(있으면 1)·빛(0.15 넘으면 1).
## 센 겹 = 그림이 수명 앞 절반(셰이더가 온전히 그리는 동안)·조각 묶음 앞 절반·빛 0.3 넘음. 영웅 층(Feedback.decals)만 센다.
## now() = Vector2i(겹 종류, 센 겹 종류), count() = + 그림 장 수.


static func now() -> Vector2i:
	var r := count()
	return Vector2i(r.x, r.y)


## Vector3i(겹 종류, 센 겹 종류, 그림 장 수). 겹 종류 = 같은 그림이 여러 장이면 한 겹 (원칙의 '겹'), 장 수 = 화면에 뜬 그림 전부.
static func count() -> Vector3i:
	var fb := Feedback.instance
	if fb == null or fb.decals == null:
		return Vector3i.ZERO
	var dec := fb.decals
	var seen := {}
	var strong := {}
	var n := 0
	for it: Dictionary in dec.get("_items"):
		var k := float(it["t"]) / maxf(float(it["life"]), 0.001)
		var key: Variant = it["data"]
		n += 1
		seen[key] = true
		if k < 0.5:
			strong[key] = true
		if float(it.get("glow", 0.0)) > 0.15 and k < 0.6:
			seen["glow"] = true
			if float(it["glow"]) > 0.3:
				strong["glow"] = true
	for st: Dictionary in dec.get("_strips"):
		var key: Variant = st["data"] if st["data"] != null else st["tex"]
		n += 1
		seen[key] = true
		if float(st["t"]) / maxf(float(st["life"]), 0.001) < 0.5:
			strong[key] = true
	for g: Dictionary in dec.ground.get("_items"):
		if float(g.get("t", 0.0)) / maxf(float(g.get("life", 1.0)), 0.001) < 0.9:
			n += 1
			seen["g" + str(g.get("tex"))] = true
	for p: Dictionary in dec.pieces.get("_sets"):
		n += 1
		seen["p" + str(p["data"])] = true
		if float(p["t"]) / maxf(float(p["life"]), 0.001) < 0.5:
			strong["p" + str(p["data"])] = true
	if fb.skill_vfx and fb.skill_vfx.count() > 0:
		seen["v"] = true
	return Vector3i(seen.size(), strong.size(), n)


## 겹마다 어디서 왔는지 (그림 파일 이름 × 개수): 어느 그림이 겹 수를 키우는지 보려고.
static func sources() -> String:
	var fb := Feedback.instance
	if fb == null or fb.decals == null:
		return ""
	var dec := fb.decals
	var n := {}
	for it: Dictionary in dec.get("_items"):
		_add(n, "d:" + _name(it["data"]))
	for s: Dictionary in dec.get("_strips"):
		_add(n, "s:" + (_name(s.get("data")) if s.get("data") != null else "t:" + (s["tex"] as Texture2D).resource_path.get_file().get_basename()))
	for g: Dictionary in dec.ground.get("_items"):
		_add(n, "g:" + _name(g.get("data")))
	for p: Dictionary in dec.pieces.get("_sets"):
		_add(n, "p:" + _name(p.get("data")))
	var out := PackedStringArray()
	for k in n:
		out.append("%s×%d" % [k, n[k]])
	return ",".join(out)


static func _add(n: Dictionary, k: String) -> void:
	n[k] = int(n.get(k, 0)) + 1


static func _name(d: Variant) -> String:
	if d is SkillVfxData:
		var v := d as SkillVfxData
		if v.resource_path != "":
			return v.resource_path.get_file().get_basename()
		var t: Texture2D = v.decal if v.decal else (v.ground_art if v.ground_art else null)
		return "~" + (t.resource_path.get_file().get_basename() if t else "?")
	return "?"
