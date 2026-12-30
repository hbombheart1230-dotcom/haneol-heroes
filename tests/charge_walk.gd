class_name ChargeWalk
extends RefCounted
## 적 자료 안의 움직이는 공격(돌진, 달려가는 물결)과 띠 표시를 모두 찾는다 (시험용, 38 그림과 맞는 때).

const DIRS := ["res://data/enemies", "res://data/enemies/boss_modes", "res://data/enemies/waki"]


## 대장 자료들 [파일 이름, EnemyData].
static func bosses() -> Array:
	var out := []
	for dir: String in DIRS:
		for f in ResourceLoader.list_directory(dir):
			if f.ends_with(".tres"):
				var d := load(dir.path_join(f)) as EnemyData
				if d and d.is_boss:
					out.append([f.get_basename(), d])
	return out


static func all() -> Array:
	var out := []
	for dir: String in DIRS:
		for f in ResourceLoader.list_directory(dir):
			if f.ends_with(".tres") and load(dir.path_join(f)) is EnemyData:
				out.append([f.get_basename(), load(dir.path_join(f))])
	return out


## r 안에 (이어치기·단계·뽑기·광폭까지) 든 공격들.
static func attacks(r: Resource) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	_walk(r, {}, out, r)
	return out


static func _walk(v: Variant, seen: Dictionary, out: Array[EnemyAttackData], root: Resource) -> void:
	if v is Array:
		for x: Variant in v:
			_walk(x, seen, out, root)
	elif v is Dictionary:
		for x: Variant in (v as Dictionary).values():
			_walk(x, seen, out, root)
	elif v is Resource and not (v is Texture or v is Script or v is EnemyFxSet or v is AudioStream or v is Mesh or v is PackedScene):
		if seen.has(v) or (v is EnemyData and v != root):
			return
		seen[v] = true
		if v is EnemyAttackData:
			out.append(v)
		for p in (v as Resource).get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE and int(p["type"]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
				_walk((v as Resource).get(p["name"]), seen, out, root)
