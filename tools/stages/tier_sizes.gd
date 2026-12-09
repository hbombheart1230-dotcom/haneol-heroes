extends SceneTree
## 등급 크기 사다리 (사용자 12-09 'A·등급 규칙 응'): 전장마다 졸병 화면 키(쉬기 첫 칸 그림의 높이·너비 중 큰 쪽 × sprite_scale의 가운데 값)를 재고
## 정예 = 졸병 ×1.15, 중간 우두머리 < ×1.35면 ×1.35로, 우두머리 < ×1.65면 ×1.65로 맞춘다. 겉 크기만 (판정 반지름 그대로).
## 1장 전장에서 닿는 적은 건드리지 않는다 (1장이 기준). 실시간 3D 적(data/live3d/<id>.tres)은 화면 틀이 구운 칸과 달라 건너뛴다. 여러 전장이 쓰는 적은 졸병 키가 가장 큰 전장 기준 (작아지지 않게).
## godot --headless --path . -s res://tools/stages/tier_sizes.gd [-- --write] [--list]   (--write 없으면 표만, --list는 전장별 등급 목록)

const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
const STAGES := ["myeongnyang_1597", "noryang_1598", "tsushima_1419", "four_garrisons_1443", "yodong_402",
	"silla_relief_400", "chochungdo2_garden", "mukpodo_garden"]
const MUL := [1.0, 1.15, 1.35, 1.65]

var _h_cache := {}


func _initialize() -> void:
	var write := OS.get_cmdline_user_args().has("--write")
	var ch1 := {}
	for s: String in CH1:
		for d: EnemyData in _enemies(s):
			ch1[d.resource_path] = true
	var want := {}  # path -> [target_px, stage, tier, now_px]
	for s: String in STAGES:
		var ds := _enemies(s)
		var grunts: Array = []
		for d: EnemyData in ds:
			if TierLookData.tier(d) == 0 and _h(d) > 0.0:
				grunts.append(_h(d) * d.sprite_scale)
		grunts.sort()
		if grunts.is_empty():
			print("[tier] %s: 졸병 없음" % s)
			continue
		var g: float = grunts[grunts.size() / 2]
		print("[tier] %s 졸병 키 %.0f (졸병 %d)" % [s, g, grunts.size()])
		if OS.get_cmdline_user_args().has("--list"):
			for d: EnemyData in ds:
				print("[list] %s %d %s %.0f" % [s, TierLookData.tier(d), d.id, _h(d) * d.sprite_scale])
		for d: EnemyData in ds:
			var t := TierLookData.tier(d)
			if t == 0 or ch1.has(d.resource_path) or _h(d) <= 0.0:
				continue
			if ResourceLoader.exists("res://data/live3d/%s.tres" % d.id):
				print("[tier] %-28s %-20s 등급 %d  실시간 3D — 구운 칸으로 못 잼, 그대로" % [d.id, s, t])
				continue
			var now := _h(d) * d.sprite_scale
			var target: float = g * MUL[t]
			if t >= 2 and now >= target:
				continue  # 중간·우두머리는 아래만 올린다
			var prev: Array = want.get(d.resource_path, [])
			if prev.is_empty() or target > float(prev[0]):
				want[d.resource_path] = [target, s, t, now]
	for p: String in want:
		var w: Array = want[p]
		var d := load(p) as EnemyData
		var k: float = float(w[0]) / float(w[3])
		if absf(k - 1.0) < 0.01:
			continue
		print("[tier] %-28s %-20s 등급 %d  %3.0f -> %3.0f px  (scale %.4f -> %.4f)" % [
			d.id, w[1], w[2], w[3], w[0], d.sprite_scale, d.sprite_scale * k])
		if write:
			_write(p, d, k)
	quit()


func _write(p: String, d: EnemyData, k: float) -> void:
	var f := FileAccess.open(p, FileAccess.READ)
	var lines := f.get_as_text().split("\n")
	f.close()
	for i in lines.size():
		if lines[i].begins_with("sprite_scale = "):
			lines[i] = "sprite_scale = %s" % _num(d.sprite_scale * k)
		elif lines[i].begins_with("sprite_offset = "):
			lines[i] = "sprite_offset = Vector2(%s, %s)" % [_num(d.sprite_offset.x * k), _num(d.sprite_offset.y * k)]
	f = FileAccess.open(p, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()


func _num(v: float) -> String:
	return String.num(snappedf(v, 0.0001))


## 쉬기 첫 칸 그림 크기 (칸 px): 높이와 너비 중 큰 쪽 (다람쥐·말 탄 적처럼 옆으로 긴 몸도 키처럼 잰다).
func _h(d: EnemyData) -> float:
	var s := d.sprite_sheet
	if s == null or not s.has_anim("idle"):
		return 0.0
	if _h_cache.has(s.resource_path):
		return _h_cache[s.resource_path]
	var img := s.frame_texture("idle", 0, 0).get_image()
	var h := float(maxi(img.get_used_rect().size.x, img.get_used_rect().size.y)) if img else 0.0
	_h_cache[s.resource_path] = h
	return h


func _enemies(stage: String) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	var seen := {}
	var todo: Array = [load("res://data/stages/%s.tres" % stage)]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream \
				or v is SpriteSheetSet or (v is StageTheme and v.resource_path.get_file().get_basename() != stage):
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is EnemyData:
			out.append(v)
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out
