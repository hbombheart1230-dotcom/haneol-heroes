extends SceneTree
## 수치 관리표 뽑기 (tools/stats_table/README.md): 데이터 리소스를 실제로 load해서 (상속·기본값까지) JSON 한 장으로.
## 게임 코드는 부르지 않는다 — Resource의 속성 목록만 읽는다. 그림·소리·색 같은 보이는 것만 다루는 속성은 뺀다.
## 쓰는 법: godot --headless --path <판 checkout> --script <이 파일> -- out=<json> label=<이름> sha=<커밋> date=<날짜> ref=<가지>

## 뿌리 목록: 이름 → 폴더(바로 아래 .tres만) 또는 파일. 끝이 /**이면 아래 폴더까지.
const ROOTS := {
	"heroes": "res://data/heroes",
	"enemies": "res://data/enemies",
	"stages": "res://data/stages",
	"difficulty": "res://data/difficulty",
	"traits": "res://data/enemies/traits/**",
	"upgrades": "res://data/upgrades",
	"growth": "res://data/feel/skill_growth.tres",
	"autofinish": "res://data/feel/auto_finish.tres",  # 18.2 후보 4타 자동 (없는 판은 빈 목록)
	"herocc": "res://data/feel/hero_cc_feel.tres",  # 18.2 후보 영웅 제어 B
	"runs": "res://data/runs",
}
## 통째로 건너뛰는 엔진 형 (경로만 남긴다).
const SKIP_TYPES := ["Texture2D", "AudioStream", "Font", "Mesh", "Material", "Shader", "PackedScene", "Gradient", "Curve"]
## 통째로 건너뛰는 스크립트 형: 보이는 것·소리만.
const SKIP_CLASSES := ["SpriteSheetSet", "SkillVfxData", "ShotLookData", "DashLookData", "DashTrailData", "StageLook",
	"VoiceData", "StepFxData", "StageSong", "IntroData", "HeroSelectAura", "PropOccluderData", "EdgeBankData",
	"EnemyClarity", "ZoneHopFeel", "SwingTrailData", "VfxBrushParts", "VfxRamp", "HeroLineLook"]
## 이름에 이 조각이 들어간 속성은 뺀다 (색·그림·소리·지도 꼴).
const SKIP_PROP := "(color|tint|_rim|^rim|sprite|_art$|^art|sfx|anim|vignette|shadow|glow|ghost|halo|^sat_|(^|_)ink(_|$)|music|look|trail|texture|icon|portrait|offset|^seed$|grass_|rock_|^prop_|walk_area|blockers|^floor_|wash|background|squash|^land_|glyph|proj_|_vfx$|^vfx_(cast|hit|impact)|cutin|bright|contrast|^body_lift|tell$|card_art|select_art|camera_|story|tagline|subtitle|victory_line|hint$|prompt|_alpha$|^alpha$|_shake$)"

var _res := {}
var _busy := {}
var _skip_re := RegEx.new()


func _init() -> void:
	_skip_re.compile(SKIP_PROP)
	var args := _args()
	var out_path: String = args.get("out", "res://build/stats_table/part.json")
	var roots := {}
	for name in ROOTS:
		var list: Array = []
		for p in _files(ROOTS[name]):
			var r := load(p)
			if r is Resource:
				_ser(r, 0)
				if _res.has(p):  # 건너뛴 형(그림·소리 등)은 목록에서도 뺀다
					list.append(p)
		roots[name] = list
	var doc := {
		"meta": {"label": args.get("label", ""), "sha": args.get("sha", ""), "date": args.get("date", ""),
			"ref": args.get("ref", ""), "extracted": Time.get_datetime_string_from_system(true),
			"godot": Engine.get_version_info().get("string", "")},
		"roots": roots,
		"res": _res,
		"staged": _staged(roots.get("heroes", [])),
	}
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("stats_table: cannot write %s" % out_path)
		quit(1)
		return
	f.store_string(JSON.stringify(doc, "", false))
	f.close()
	print("stats_table: %d resources → %s" % [_res.size(), out_path])
	quit(0)


## 기술 단계 0~4 사본 (메인 12-08 '기술 나란히'): 게임 코드 SkillGrowthData.scaled_def를 그대로 불러 단계별 판정 크기·4단계 '하나 더'를
## 넣은 사본을 뽑는다 — 표가 단계 배율을 따로 흉내 내지 않게. {영웅 경로: {칸: [단계 0..4 사본]}}. 성장 자료가 없는 옛 판은 빈 사전.
func _staged(hero_paths: Array) -> Dictionary:
	var out := {}
	var gs: Script = load("res://scripts/data/skill_growth_data.gd") if ResourceLoader.exists("res://scripts/data/skill_growth_data.gd") else null
	if gs == null:
		return out
	var g: Resource = gs.call("get_default")
	if g == null or not g.has_method("scaled_def"):
		return out
	# 4단계는 판마다 열려야(top_open) 쓰이고, 난이도 상한(mode)도 건다: 표는 단계 0~4를 다 보이게 열고 상한을 끈다 (어려움·지옥 끝 = 4단계).
	if "top_open" in gs:
		gs.set("top_open", true)
	if "mode" in gs:
		gs.set("mode", -1)
	for hp in hero_paths:
		var h: Resource = load(hp)
		var kit: Resource = h.get("kit") if h != null and "kit" in h else null
		if kit == null:
			continue
		var slots := {}
		for slot in ["tap", "dash", "counter", "charge"]:
			var d: Resource = kit.get(slot) if slot in kit else null
			if d == null or not ("vfx_level" in d):
				continue
			var list: Array = []
			for lv in g.get("stage_from"):
				var c: Resource = d.duplicate()
				c.set("vfx_level", lv)
				list.append(_ser_res(g.call("scaled_def", c), 1))
			slots[slot] = list
		out[hp] = slots
	return out


func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		var i := a.find("=")
		if i > 0:
			d[a.substr(0, i)] = a.substr(i + 1)
	return d


func _files(root: String) -> Array:
	if root.ends_with(".tres"):
		return [root] if ResourceLoader.exists(root) else []
	var deep := root.ends_with("/**")
	var dir := root.trim_suffix("/**")
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	var files := d.get_files()
	files.sort()
	for f in files:
		if f.ends_with(".tres"):
			out.append(dir + "/" + f)
	if deep:
		var subs := d.get_directories()
		subs.sort()
		for s in subs:
			out.append_array(_files(dir + "/" + s + "/**"))
	return out


func _ser(v: Variant, depth: int) -> Variant:
	match typeof(v):
		TYPE_NIL:
			return null
		TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return v
		TYPE_FLOAT:
			return null if (is_nan(v) or is_inf(v)) else snappedf(v, 0.0001)
		TYPE_STRING_NAME, TYPE_NODE_PATH:
			return String(v)
		TYPE_COLOR:
			return "#" + (v as Color).to_html()
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [_ser(float(v.x), 0), _ser(float(v.y), 0)]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [_ser(float(v.x), 0), _ser(float(v.y), 0), _ser(float(v.z), 0)]
		TYPE_RECT2:
			return [v.position.x, v.position.y, v.size.x, v.size.y]
		TYPE_OBJECT:
			return _ser_res(v as Resource, depth)
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[str(k)] = _ser(v[k], depth + 1)
			return d
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, \
		TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY:
			if typeof(v) != TYPE_ARRAY and v.size() > 48:
				return {"_n": v.size()}
			var a: Array = []
			for x in v:
				a.append(_ser(x, depth + 1))
			return a
	return str(v)


func _class_of(r: Resource) -> String:
	var s := r.get_script() as Script
	while s != null:
		var n := String(s.get_global_name())
		if n != "":
			return n
		s = s.get_base_script()
	return r.get_class()


func _ser_res(r: Resource, depth: int) -> Variant:
	if r == null:
		return null
	for t in SKIP_TYPES:
		if r.is_class(t):
			return null
	var cls := _class_of(r)
	if cls in SKIP_CLASSES:
		return null
	var p := r.resource_path
	var own_file := p != "" and not p.contains("::")
	if own_file:
		if not (_res.has(p) or _busy.has(p)):
			_busy[p] = true
			_res[p] = _obj(r, cls, 0)
			_busy.erase(p)
		return {"_ref": p}
	if depth > 14:
		return {"_class": cls, "_deep": true}
	return _obj(r, cls, depth)


func _obj(r: Resource, cls: String, depth: int) -> Dictionary:
	var o := {"_class": cls}
	for prop in r.get_property_list():
		var usage: int = prop.usage
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (usage & PROPERTY_USAGE_STORAGE):
			continue
		var n: String = prop.name
		if _skip_re.search(n) != null and not n.ends_with("_radius") and not n.begins_with("trail_slow") and n != "glyphs":  # 판정 반경은 이름에 glyph·trail이 있어도 남김 (단계 크기 hit_props, 12-06)
			continue
		var v: Variant = r.get(n)
		if prop.hint == PROPERTY_HINT_ENUM and typeof(v) == TYPE_INT:
			o[n] = _enum_name(prop.hint_string, v)
			continue
		var sv: Variant = _ser(v, depth + 1)
		if sv == null and typeof(v) == TYPE_OBJECT and v != null:
			continue  # 건너뛴 그림·소리
		o[n] = sv
	return o


func _enum_name(hint: String, v: int) -> String:
	var i := 0
	for part in hint.split(","):
		var bits := part.split(":")
		var val := int(bits[1]) if bits.size() > 1 else i
		if val == v:
			return bits[0].strip_edges()
		i = val + 1
	return str(v)
