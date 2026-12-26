class_name SpriteSheetSet
extends Resource
## 구워진 8방향 스프라이트 시트 묶음 (tools/bake/bake_sprites.gd가 만든다).
## 시트 하나 = 애니메이션 하나. 행 = 방향(화면 오른쪽부터 시계 방향 45도씩), 열 = 프레임.

@export var frame_size: int = 192
@export var directions: int = 8
@export var anim_names: PackedStringArray = PackedStringArray()
## 옛 꼴: 그림을 바로 문다 (시트를 읽으면 그림도 다 올라간다). 손으로 만든 시트·시험용. 비면 texture_paths를 쓴다.
@export var textures: Array[Texture2D] = []
## 그림 파일 경로 (동작 순서). 그림은 처음 쓸 때 읽는다 (texture): 영웅 데이터·다른 전장 적 데이터를 읽어도
## 그 그림이 GPU에 오르지 않게 (14.1 한 판에 2.4GB 중 영웅 2D 시트 956MB, 끊김 12-04). 판 시작 때는 그 전장 적만 미리 읽는다 (SheetPreload).
@export var texture_paths: PackedStringArray = PackedStringArray()
## 빈 여백을 빼고 빽빽하게 담은 시트 (tools/art/pack_sheets.py): 동작마다 [x, y, w, h, ox, oy] × (방향 × 프레임) —
## 담긴 그림 자리와 원래 칸 안 자리. 비면 격자 시트. 칸은 AtlasTexture region + margin으로 원래 크기 그대로 되살린다.
@export var packed_regions: Array[PackedInt32Array] = []
## 담은 시트의 동작마다 원래 칸 크기(px) (담으면 그림 높이로 칸을 알 수 없다).
@export var cell_sizes: PackedInt32Array = PackedInt32Array()
## 담을 때 조각 둘레에 둔 빈 여유(px): 이 시트를 쓰는 적의 테두리 셰이더가 닿는 거리 이상 (SheetPack.reach, 시험이 지킨다).
@export var packed_pad: int = 0
@export var frame_counts: PackedInt32Array = PackedInt32Array()
@export var fps: PackedFloat32Array = PackedFloat32Array()
@export var loops: Array[bool] = []
## 동작마다 맞닿는 프레임 (피해·멈춤·소리가 나는 칸, 없으면 -1). 굽기 작업의 strike(초)에서.
@export var strike_frames: PackedInt32Array = PackedInt32Array()
## 동작마다 무기 끝 위치 (칸 가운데 기준 px, [방향 × 프레임 수 + 프레임]). 공격·던지기만, 나머지는 빈 배열.
@export var tips: Array[PackedVector2Array] = []


## 같은 시트는 SpriteFrames를 한 번만 만든다 (적 30마리가 공유).
static var _cache: Dictionary = {}
var _loaded: Array[Texture2D] = []
var _frames := {}
var _cells := {}  # Vector3i(동작, 방향, 칸) → 잘라 둔 칸 그림 (cell_texture)


## 동작 수 (그림 칸 수).
func texture_count() -> int:
	return maxi(textures.size(), texture_paths.size())


## 동작 i의 그림. 경로만 있으면 처음 부를 때 읽는다.
func texture(i: int) -> Texture2D:
	if i < 0:
		return null
	if i < textures.size() and textures[i] != null:
		return textures[i]
	if i >= texture_paths.size() or texture_paths[i] == "":
		return null
	if _loaded.size() < texture_paths.size():
		_loaded.resize(texture_paths.size())
	if _loaded[i] == null:
		_loaded[i] = load(texture_paths[i]) as Texture2D
	return _loaded[i]


## 한 칸 그림 (build_sprite_frames의 그 칸과 같은 그림·자리). 그 동작 그림만 읽는다 — 3D 영웅의 내닫기 잔상처럼
## 구운 칸 하나만 쓰는 곳이 시트 전체(영웅은 250MB 안팎)를 올리지 않게.
func frame_texture(anim: String, dir: int, frame: int) -> AtlasTexture:
	var i := anim_names.find(anim)
	if i < 0:
		return null
	var key := Vector3i(i, dir, frame)
	if not _frames.has(key):
		_frames[key] = _cell_texture(i, dir, frame)
	return _frames[key]


## 잔상처럼 한 칸만 쓰는 곳용: 그 동작의 frame 칸을 모든 방향으로 잘라 작은 그림(원래 칸 크기, 둘레 여백 그대로)으로 둔다.
## 시트 그림은 읽어 자르는 동안만 쥔다 (영웅 시트 한 장 12~16MB가 판 내내 올라와 있지 않게). 이미 읽혀 있으면 그것을 쓴다.
## 잘라 두지 못하면(그림 없음·압축 그림) false — 부른 쪽이 frame_texture로 돌아간다.
func bake_cells(anim: String, frame: int) -> bool:
	var i := anim_names.find(anim)
	if i < 0 or directions <= 0:
		return false
	if _cells.has(Vector3i(i, 0, frame)):
		return true
	var tex: Texture2D = _loaded[i] if i < _loaded.size() and _loaded[i] != null else null
	if tex == null and i < textures.size():
		tex = textures[i]
	if tex == null and i < texture_paths.size() and texture_paths[i] != "":
		tex = load(texture_paths[i]) as Texture2D  # 여기서만 쥔다 (_loaded에 안 둔다)
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		return false
	if img.is_compressed() and img.decompress() != OK:
		return false
	var cell := cell_sizes[i] if i < cell_sizes.size() and cell_sizes[i] > 0 else maxi(frame_size, img.get_height() / directions)
	for d in directions:
		var out := Image.create_empty(cell, cell, false, img.get_format())
		if is_packed(i):
			var k := (d * frame_counts[i] + frame) * 6
			var r := packed_regions[i]
			out.blit_rect(img, Rect2i(r[k], r[k + 1], r[k + 2], r[k + 3]), Vector2i(r[k + 4], r[k + 5]))
		else:
			out.blit_rect(img, Rect2i(frame * cell, d * cell, cell, cell), Vector2i.ZERO)
		_cells[Vector3i(i, d, frame)] = ImageTexture.create_from_image(out)
	return true


## bake_cells로 잘라 둔 칸 그림 (없으면 지금 자르고, 못 자르면 frame_texture의 시트 한 칸).
func cell_texture(anim: String, dir: int, frame: int) -> Texture2D:
	var i := anim_names.find(anim)
	if i < 0:
		return null
	if not _cells.has(Vector3i(i, dir, frame)) and not bake_cells(anim, frame):
		return frame_texture(anim, dir, frame)
	return _cells.get(Vector3i(i, dir, frame))


## 읽어 둔 그림·칸을 놓는다 (전장이 바뀔 때 SheetPreload가). 그 칸을 쓰는 적이 남아 있으면 그 적이 다 쓸 때까지 남는다.
func release() -> void:
	_loaded.clear()
	_frames.clear()
	_cells.clear()
	_cache.erase(resource_path if resource_path != "" else str(get_instance_id()))


## 동작 i의 그림을 이미 읽어 두었는지 (미리 읽기 시험용). 경로가 아니라 그림을 바로 가진 시트는 늘 참.
func is_loaded(i: int) -> bool:
	if i < textures.size() and textures[i] != null:
		return true
	return i >= 0 and i < _loaded.size() and _loaded[i] != null


## 그림을 모두 지금 읽는다 (판 시작 때: 적이 처음 나오는 틀에 읽느라 끊기지 않게).
func preload_textures() -> void:
	for i in texture_count():
		texture(i)


func shared_sprite_frames() -> SpriteFrames:
	var key := resource_path if resource_path != "" else str(get_instance_id())
	if not _cache.has(key):
		_cache[key] = build_sprite_frames()
	return _cache[key]


## 되풀이 동작인지 (달리기·돌진 등: 예고 진행으로 칸을 고르지 않고 그냥 돈다).
func is_loop(anim: String) -> bool:
	var i := anim_names.find(anim)
	return i >= 0 and i < loops.size() and loops[i]


func has_anim(anim: String) -> bool:
	return anim_names.has(anim)


func frame_count(anim: String) -> int:
	var i := anim_names.find(anim)
	return frame_counts[i] if i >= 0 else 0


## 맞닿는 프레임 번호. 기록이 없으면 마지막 프레임의 앞 (가운데보다 조금 뒤).
func strike_frame(anim: String) -> int:
	var i := anim_names.find(anim)
	if i < 0:
		return 0
	if i < strike_frames.size() and strike_frames[i] >= 0:
		return strike_frames[i]
	return clampi(int(frame_counts[i] * 0.6), 0, frame_counts[i] - 1)


## 무기 끝 (칸 가운데 기준 px). 기록이 없으면 Vector2.INF.
func tip(anim: String, dir: int, frame: int) -> Vector2:
	var i := anim_names.find(anim)
	if i < 0 or i >= tips.size() or tips[i].is_empty():
		return Vector2.INF
	var k := dir * frame_counts[i] + clampi(frame, 0, frame_counts[i] - 1)
	return tips[i][k] if k >= 0 and k < tips[i].size() else Vector2.INF


## 동작 i의 칸 크기(px, 그림 높이로 재므로 그림을 읽는다 — 그림을 그릴 때만 부른다). 보통 frame_size, 칼끝이 잘리는 큰 동작(뛰어넘기)만 더 큰 칸으로 구워 시트 높이로 읽는다
## (그림 밀도는 같게 굽는다: 칸만 크고 캐릭터 크기는 그대로).
func cell_size(i: int) -> int:
	if i >= 0 and i < cell_sizes.size() and cell_sizes[i] > 0:
		return cell_sizes[i]
	var tex := texture(i) if i >= 0 and i < texture_count() else null
	if tex == null or directions <= 0:
		return frame_size
	return maxi(frame_size, tex.get_height() / directions)


## "<anim>_<dir>" 이름의 애니메이션들을 가진 SpriteFrames를 만든다.
func build_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for i in anim_names.size():
		for d in directions:
			var name := StringName("%s_%d" % [anim_names[i], d])
			sf.add_animation(name)
			sf.set_animation_speed(name, fps[i])
			sf.set_animation_loop(name, loops[i])
			for f in frame_counts[i]:
				sf.add_frame(name, _cell_texture(i, d, f))
	return sf


## 동작 i, 방향 d, 프레임 f 칸 그림: 격자 시트면 그 칸, 담은 시트면 담긴 자리 + 둘레 여백(margin)으로 원래 칸 크기·자리 그대로.
func _cell_texture(i: int, d: int, f: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = texture(i)
	var cell := cell_size(i)
	if is_packed(i):
		var k := (d * frame_counts[i] + f) * 6
		var r := packed_regions[i]
		at.region = Rect2(r[k], r[k + 1], r[k + 2], r[k + 3])
		at.margin = Rect2(r[k + 4], r[k + 5], cell - r[k + 2], cell - r[k + 3])
	else:
		at.region = Rect2(f * cell, d * cell, cell, cell)
	return at


## 동작 i가 빽빽하게 담긴 시트인지.
func is_packed(i: int = 0) -> bool:
	return i >= 0 and i < packed_regions.size() and not packed_regions[i].is_empty()


## 화면 방향 벡터 → 방향 번호 (0 = 오른쪽, 시계 방향).
func dir_index(v: Vector2) -> int:
	if v.length_squared() < 0.0001:
		return mini(2, directions - 1)  # 아래(정면). 한 방향 시트(세운 방패)는 0
	return posmod(roundi(v.angle() / (TAU / directions)), directions)


## 방향 번호, 단 지금 방향(current)에서 칸 경계를 margin_deg 이상 넘어야 바꾼다.
## 손가락이 경계 근처에서 떨릴 때 두 방향 그림이 번갈아 깜빡이지 않게 (끊겨 보임 방지).
func dir_index_sticky(v: Vector2, current: int, margin_deg: float = 10.0) -> int:
	if v.length_squared() < 0.0001 or current < 0:
		return dir_index(v) if current < 0 else current
	var sector := TAU / directions
	var center := current * sector
	var diff := absf(wrapf(v.angle() - center, -PI, PI))
	if diff <= sector * 0.5 + deg_to_rad(margin_deg):
		return current
	return dir_index(v)
