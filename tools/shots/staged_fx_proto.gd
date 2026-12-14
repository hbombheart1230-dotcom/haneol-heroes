class_name StagedFxProto
extends RefCounted
## '단계적 5겹' 시제품 (telegraph-readable 12-14, 연구 가지에서만): 순신·와키 데이터를 불러온 뒤 메모리에서만 바꾼다 (파일은 그대로).
## 숫자는 fx_layer_research_12-14 원칙: 동시 ≤3 · 50% 넘는 겹 ≤2 · 정점 앞 25% · 다음 겹 = 앞 겹 60% 지점 · 흰·크림 0 ·
## 빛 ≤0.15(영웅)/≤0.25(대장) · 연기 ≤0.45·≤0.6초 · 바닥 ≤0.35·≤1.2초·≤본체 1.1배.
## S1 = 시간표 맞춤 (데이터만), S2 = S1 + 겹을 멈춤 풀린 뒤로 (+ 예고 쪽 마·라는 호출한 쪽에서), S3 = 겹 없이 한 장 연속 그림 (layered 셰이더).
## W = 와키 수 (S1 규칙을 대장에: 빛 ≤0.25, 본체 0.5~0.7초, 바닥 하나; 겹을 더하지 않고 바닥 자국만 베기 60% 지점으로 미룸 — 와키는 이미 동시 ≤3, 셋이 한꺼번에 뜨는 게 문제).

const YI := ["res://data/vfx/skill/yi_sun_sin_haeryong.tres", "res://data/vfx/skill/yi_sun_sin_haeryong_fan_burst.tres",
	"res://data/vfx/skill/yi_sun_sin_pado.tres", "res://data/vfx/skill/yi_sun_sin_pado_burst.tres",
	"res://data/vfx/skill/yi_sun_sin_pado_pillar.tres", "res://data/vfx/skill/yi_sun_sin_counter.tres",
	"res://data/vfx/skill/yi_sun_sin_haeil.tres", "res://data/vfx/skill/yi_sun_sin_haeil_break.tres",
	"res://data/vfx/skill/yi_sun_sin_storm_spray.tres"]
const L := "res://data/vfx/skill/yi_layers/"
const WAKI := "res://data/vfx/enemy/waki_fx.tres"
## S2: 기술마다 멈춤 길이 (초, 지금 값 근사 — 겹은 이 뒤에 풀림). 4번 다 모음 = full_release_stop.
## 성장 단계 얹기 그림 (StageAccent) 들이 있는 파일: 기술 모습 3·4단계의 '5겹'은 대부분 여기서 온다 (본 그림 0~0.18초 안에 다 뜸).
const ACC := ["res://data/heroes/yi_sun_sin.tres", "res://data/feel/stage_look/yi_sun_sin.tres",
	"res://data/heroes/blade_storm/yi_sun_sin.tres"]
const STOP := {"haeryong": 0.07, "pado": 0.06, "counter": 0.1, "haeil": 0.08}


static func apply(tag: String) -> void:
	match tag:
		"S1":
			_yi_s1(false)
			_accents(0.0)
		"S2":
			_yi_s1(true)
			_accents(0.08)
		"S3":
			_yi_s3()
			_accents(-1.0)
	if tag in ["S1", "S2", "W"]:
		_waki()


static func _main(v: SkillVfxData) -> void:
	v.glow = minf(v.glow, 0.15)
	v.piece_count = mini(v.piece_count, 4)
	v.piece_flash = minf(v.piece_flash, 0.3)  # 흰 번쩍 조각 = 빛으로 읽힘
	v.count = mini(v.count, 4)
	v.decal_layers = 1
	if v.decal_time > 0.0:
		v.decal_time = minf(v.decal_time, 0.6)
	if v.strip_time > 0.0:
		v.strip_time = minf(v.strip_time, 0.5)
	if v.ground_time > 0.0:
		v.ground_time = minf(v.ground_time, 1.0)
		v.ground_color.a = minf(v.ground_color.a, 0.35)
		if v.decal_size > 0.0:
			v.ground_size = minf(v.ground_size, v.decal_size * 1.1)


static func _life(v: SkillVfxData) -> float:
	return v.decal_time if v.has_decal() else (v.strip_time if v.strip_time > 0.0 else 0.5)


static func _key(path: String) -> String:
	for k in STOP:
		if k in path:
			return k
	return "haeryong"


static func _yi_s1(after_stop: bool) -> void:
	var smoke := load(L + "smoke.tres") as SkillVfxData
	smoke.decal_time = 0.5
	smoke.decal_layers = 1
	smoke.proto_bright = 0.55  # 크림 테두리 → 회먹
	var ground := load(L + "ground.tres") as SkillVfxData
	ground.ground_time = 1.0
	ground.ground_color.a = 0.35
	var bits := load(L + "bits.tres") as SkillVfxData
	bits.count = 4
	var done := {}
	for p in YI:
		var v := load(p) as SkillVfxData
		_main(v)
		var s := v.stack
		if s == null or done.has(s):
			continue
		done[s] = true
		var start: float = _life(v) * 0.6 + (STOP[_key(p)] if after_stop else 0.0)
		var keep: Array[SkillVfxData] = []
		var dl := PackedFloat32Array()
		var sz := PackedFloat32Array()
		for i in s.layers.size():
			var l := s.layers[i]
			if l == null:
				continue
			if l == ground and v.ground_time > 0.0:
				continue  # 바닥은 한 장만 (본체에 이미 있음)
			keep.append(l)
			dl.append(start + 0.05 * keep.size() - 0.05)
			sz.append(minf(s.sizes[i] if i < s.sizes.size() else 1.0, 0.6 if l == smoke else 1.1))
		s.layers = keep
		s.delays = dl
		s.sizes = sz


## 얹기 그림: extra < 0 = 끔 (S3 한 장). 아니면 본 그림 60% 지점(0.36초, 본 그림 ≤0.6초) + extra 뒤에 차례로 (간격 ≥0.08초),
## 자리는 둘까지, 판정 반경 0.6 안쪽으로 (판정 끝 = 맞는 적 자리를 덮지 않게).
static func _accents(extra: float, roots: Array = []) -> void:
	var list: Array[StageAccent] = []
	var looks: Array = [load(ACC[2])]
	for p in ACC:
		_collect(load(p), list, 0)
	for r in roots:  # 판에서 복사된 영웅·기술 데이터 (판 시작 때 깊게 복사돼 파일 쪽만 바꾸면 안 먹음)
		_collect(r, list, 0, looks)
	for bs: BladeStormLook in looks:
		_storm(bs, extra)
	for a in list:
		if extra < 0.0:
			a.from_stage = 99
			continue
		a.delay = maxf(a.delay, 0.36 + extra)
		a.step = maxf(a.step, 0.08)
		var pts := PackedVector2Array()
		for i in mini(a.points.size(), 2):
			var q := a.points[i]
			pts.append(q.limit_length(0.6))
		a.points = pts


## 판에 이미 있는 영웅·기술 데이터에도 (StagedFxProto.apply 뒤, 영웅이 선 다음 부른다).
static func apply_live(tag: String, roots: Array) -> void:
	match tag:
		"S1":
			_accents(0.0, roots)
		"S2":
			_accents(0.08, roots)
		"S3":
			_accents(-1.0, roots)


## 4번 칼바람: 베기마다 띠 3장 + 잔상 → 동시 띠 12장. 베기마다 2장(끔이면 1장), 잔상은 0.3초 뒤.
static func _storm(bs: BladeStormLook, extra: float) -> void:
	var per := PackedInt32Array()
	for x in bs.streaks_by_stage:
		per.append(mini(x, 1 if extra < 0.0 else 2))
	bs.streaks_by_stage = per
	if extra < 0.0:
		bs.ghost_from_stage = 99
	elif bs.ghost_delay < 0.3:
		bs.ghost_delay = 0.3 + extra


static func _collect(o: Variant, out: Array[StageAccent], depth: int, looks: Array = []) -> void:
	if depth > 5 or not (o is Object) or not is_instance_valid(o):
		return
	if o is BladeStormLook and not looks.has(o):
		looks.append(o)
	if o is StageAccent:
		if not out.has(o):
			out.append(o)
		return
	if o is Node:
		return
	for pr in (o as Object).get_property_list():
		if not (pr["usage"] & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = (o as Object).get(pr["name"])
		if v is Array:
			for x in v:
				_collect(x, out, depth + 1, looks)
		elif v is Resource:
			_collect(v, out, depth + 1, looks)


static func _yi_s3() -> void:
	(load(L + "gate.tres") as VfxStackGate).on = false  # 겹 없음
	for p in YI:
		var v := load(p) as SkillVfxData
		_main(v)
		v.piece_count = 0  # 조각으로 펼치지 않고 한 장
	var fb := Feedback.instance
	if fb and fb.decals and fb.decals.material is ShaderMaterial:
		(fb.decals.material as ShaderMaterial).set_shader_parameter("layered", true)


static func _waki() -> void:
	var fx := load(WAKI) as EnemyFxSet
	var all: Array = fx.strike.duplicate()
	all.append_array(fx.impact)
	var done := {}
	for v: SkillVfxData in all:
		if v == null or done.has(v):
			continue
		done[v] = true
		v.glow = minf(v.glow, 0.25)
		v.piece_count = mini(v.piece_count, 4)
		v.piece_flash = minf(v.piece_flash, 0.3)
		v.count = mini(v.count, 4)
		v.decal_layers = 1
		if v.decal_time > 0.0:
			v.decal_time = clampf(v.decal_time, 0.5, 0.7)
		if v.ground_time > 0.0:
			v.ground_time = minf(v.ground_time, 1.2)
			v.ground_color.a = minf(v.ground_color.a, 0.35)
			if v.decal_size > 0.0:
				v.ground_size = minf(v.ground_size, v.decal_size * 1.1)
		if v.has_decal() and v.ground_time > 0.0 and v.stack == null:  # 단계: 바닥 자국은 베기 60% 지점에 (지금은 베기와 같이 뜸)
			var g := SkillVfxData.new()
			g.count = 0
			g.gold_ring = false
			g.ground_time = v.ground_time
			g.ground_size = v.ground_size
			g.ground_color = v.ground_color
			g.ground_art = v.ground_art
			v.ground_time = 0.0
			var st := VfxStackData.new()
			st.layers = [g] as Array[SkillVfxData]
			st.delays = PackedFloat32Array([v.decal_time * 0.6])
			st.sizes = PackedFloat32Array([1.1])
			v.stack = st
