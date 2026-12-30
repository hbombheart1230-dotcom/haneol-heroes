extends RefCounted
## 실시간 3D 동작 묶음 만들기: 설정의 동작마다 원본(.glb)에서 꺼내 구간을 자르고 구운 시트와 같은 길이로 맞춘다.
## 같은 영웅은 한 번만 만들어 모든 인스턴스가 나눠 쓴다 (적 8마리가 같은 모델이어도 동작 메모리는 하나).
## 3D 클래스를 쓰므로 3D를 끈 엔진(커스텀 안드로이드 템플릿)에서는 불러오지 않는다.

## 몸을 튼 동작(clip "yaw")에서 얼굴이 되돌아보는 뼈와 몫 (1 = 튼 만큼 다 되돌아본다).
const HEAD: Array[StringName] = [&"neck", &"Head"]
const HEAD_KEEP := 0.85

static var _cache: Dictionary = {}
## 만드는 중인 것 (판 시작에 프레임마다 조금씩, Live3DWarmRig — 우두머리 등장 72ms 끊김 12-08): 키 → 상태.
## 일꾼 스레드로 만들면 끝낼 때 기다리지 않은 일 때문에 엔진이 멈춰 (클라우드 촬영 종료 abort) 주 스레드에서 나눠 만든다.
static var _partial: Dictionary = {}


## durations: 동작 키 → 초 (구운 시트의 칸 수 ÷ fps). 없으면 원본 구간 길이 그대로. 만드는 중이면 남은 것을 마저.
static func get_or_build(d: Live3DHeroData, model: Node, durations: Dictionary) -> AnimationLibrary:
	while not step(d, model, durations, d.clips.size()):
		pass
	return _cache[_key(d)]


## 동작을 n개까지 더 만든다. 다 만들었으면 true (그 뒤 get_or_build는 바로 돌려준다).
static func step(d: Live3DHeroData, model: Node, durations: Dictionary, n: int = 1) -> bool:
	var key := _key(d)
	if _cache.has(key):
		return true
	if not _partial.has(key):
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var bi := skel.find_bone(d.root_bone)
		_partial[key] = {"lib": AnimationLibrary.new(), "i": 0, "sources": {},  # 파일 → 동작 (추가 파일은 동작 하나씩)
			"root": NodePath("%s:%s" % [d.skeleton_path, d.root_bone]),
			"rest": skel.get_bone_rest(bi).origin if bi >= 0 else Vector3.ZERO, "unit": _unit(skel, model)}
	var st: Dictionary = _partial[key]
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var lib: AnimationLibrary = st["lib"]
	while n > 0 and int(st["i"]) < d.clips.size():
		var c: Dictionary = d.clips[st["i"]]
		st["i"] = int(st["i"]) + 1
		n -= 1
		var src := _source(ap, String(c.get("file", "")), String(c.get("src", "")), st["sources"])
		if src == null:
			push_warning("live3d: no clip for %s" % c["key"])
			continue
		var win := ClipSlicer.window(c, src.length)
		var out_len := float(durations.get(c["key"], win.y - win.x))
		# 칸 시각표는 구운 시트 길이로 맞추는 동작(영웅)에만. 적 공격은 원본 시각 그대로 두고 직접 놓는다 (EnemySprite3D).
		var times: Array = c.get("times", []) if durations.has(c["key"]) else []
		# 박자표가 있으면 그것 (영웅 평타·던지기 등): 시트보다 길면 이어 칠 게 없을 때 붙잡는 동안 자세가 천천히 풀린다
		var beats: Array = c.get("beats", [])
		if beats.size() >= 2:
			out_len = maxf(out_len, float((beats[-1] as Array)[0]))
		var out := ClipSlicer.slice(src, win, out_len, bool(c.get("loop", false)), st["root"], st["rest"], times, beats,
			lift_units(c.get("lift_by", []), float(st["unit"])))
		if c.has("yaw"):
			ClipSlicer.turn(out, st["root"], float(c["yaw"]))
			ClipSlicer.face(out, model.find_children("*", "Skeleton3D", true, false)[0], st["root"], HEAD, -float(c["yaw"]) * float(c.get("face", HEAD_KEEP)))
		lib.add_animation(StringName(c["key"]), out)
	if int(st["i"]) < d.clips.size():
		return false
	_cache[key] = lib
	_partial.erase(key)
	return true


## 동작의 높이 표(m)를 뿌리 뼈 단위로 (unit = 뼈대 1이 몇 m).
static func lift_units(lift: Array, unit: float) -> Array:
	return lift.map(func(p: Array) -> Array: return [float(p[0]), float(p[1]) / unit])


## 뼈대 1이 모델에서 몇 m인가 (Meshy 모델은 뼈대가 cm라 0.01).
static func _unit(skel: Node3D, model: Node) -> float:
	var s := 1.0
	var n: Node = skel
	while n is Node3D and n != model:
		s *= (n as Node3D).scale.y
		n = n.get_parent()
	return maxf(s, 0.0001)


## 다 만들어 둔 것이 있나.
static func has_built(d: Live3DHeroData) -> bool:
	return _cache.has(_key(d))


static func _key(d: Live3DHeroData) -> String:
	var p := String(d.get_meta(&"live3d_src", d.resource_path))  # 고해상 사본도 원본과 같은 동작 묶음 (EnemySprite3D.SRC)
	return p if p != "" else str(d.get_instance_id())


static func _source(ap: AnimationPlayer, file: String, src: String, sources: Dictionary) -> Animation:
	if file == "":
		return _find(ap, src)
	if not sources.has(file) and file.get_extension() in ["res", "tres"]:  # 미리 꺼내 둔 동작 (모델·텍스처 없이)
		sources[file] = load(file) as Animation
	if not sources.has(file):
		var other: Node = (load(file) as PackedScene).instantiate()
		var oap := other.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var clips := Array(oap.get_animation_list()).filter(func(n: StringName) -> bool: return n != &"RESET")
		sources[file] = oap.get_animation(clips[0]) if clips.size() == 1 else _find(oap, src)
		other.free()
	return sources[file]


## 이름 찾기: 같은 이름 → 영문·숫자만 비교 ("Run 2" = "Run_02"). 굽기 도구의 find_anim과 같은 규칙 (줄인 것).
static func _find(ap: AnimationPlayer, src: String) -> Animation:
	for cand in src.split("|", false):
		for n in ap.get_animation_list():
			if n == cand or norm(n) == norm(cand):
				return ap.get_animation(n)
	return null


static func norm(n: String) -> String:
	var re := RegEx.create_from_string("[a-z]+|[0-9]+")
	var out := ""
	for m in re.search_all(n.to_lower()):
		var part := m.get_string()
		out += str(part.to_int()) if part.is_valid_int() else part
	return out
