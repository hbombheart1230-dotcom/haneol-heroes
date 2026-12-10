extends SceneTree
## 구운 적 시트의 빈 여백을 빼고 빽빽하게 담는다 (굽기 뒤 후처리, 끊김 12-04). godot --headless --path . -s res://tools/art/pack_sheets.gd [-- <시트 .tres> ...]
## 칸(행 = 방향, 열 = 프레임)마다 그림(알파 > 0)의 경계 상자에 pad px를 두르고(칸 밖으로는 안 나감) 조각들을 한 장에 줄줄이 담는다.
## pad = 그 시트를 쓰는 적들의 테두리·먹 테두리·번짐이 닿는 거리 (SheetPack.reach): 셰이더가 조각 밖을 읽어도 옆 조각 그림에 닿지 않고,
## 테두리가 그려지는 자리가 모두 조각 안이다. PNG는 그 자리에 담은 그림으로, .tres에는 packed_regions·cell_sizes·packed_pad를 적는다.
## 픽셀은 잘라 옮기기만 한다. 이미 담은 시트·영웅 시트·어느 적도 안 쓰는 시트는 건너뛴다.
## --repack: 이미 담은 시트 중 packed_pad가 지금 닿는 거리보다 작은 것만 격자로 되돌린 뒤 다시 담는다 (테두리 값이 커졌을 때,
## 예: 18.3 boss_ink 중간 테두리 1.5→2.0). 조각 = 그림 경계 + pad이고 그 밖은 투명이라 되돌리기에 잃는 픽셀이 없다.

const GAP := 2
## 담은 넓이가 원래의 이 비율보다 크면 담지 않는다.
const MIN_GAIN := 0.95


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var repack := args.has("--repack")
	args.erase("--repack")
	var reach := SheetPack.reach_by_sheet()
	var files: Array = args if not args.is_empty() else SheetPack.sheet_files()
	var before := 0
	var after := 0
	for path: String in files:
		if not reach.has(path):
			print("[pack] 건너뜀 (쓰는 적 없음·영웅): ", path)
			continue
		if repack and not unpack_if_short(path, int(reach[path])):
			continue
		var r := pack(path, int(reach[path]))
		if r.is_empty():
			continue
		before += r[0]
		after += r[1]
		print("[pack] %-55s pad %2d  %6.1fMB -> %6.1fMB" % [path, reach[path], r[0] * 4 / 1048576.0, r[1] * 4 / 1048576.0])
	print("[pack] 합 %.0fMB -> %.0fMB (RGBA8)" % [before * 4 / 1048576.0, after * 4 / 1048576.0])
	quit()


## 담은 시트의 pad가 reach보다 작으면 PNG를 원래 격자(칸 = cell_sizes, 행 = 방향, 열 = 프레임)로 되돌리고
## .tres의 담기 세 줄을 지운다: true (다시 담을 것). 담지 않은 시트·pad가 충분한 시트는 그대로 false.
static func unpack_if_short(tres_path: String, pad: int) -> bool:
	var sheet := ResourceLoader.load(tres_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SpriteSheetSet
	if sheet == null or not sheet.is_packed() or sheet.packed_pad >= pad:
		return false
	var done := {}  # 여러 동작이 같은 PNG를 가리키면(예: 우두머리 charge = run) 한 번만 되돌린다 — 두 번째는 이미 격자라 다시 자르면 망가짐
	for i in sheet.texture_paths.size():
		var png := ProjectSettings.globalize_path(sheet.texture_paths[i])
		if done.has(png):
			continue
		done[png] = true
		var src := Image.load_from_file(png)
		src.convert(Image.FORMAT_RGBA8)
		var cell: int = sheet.cell_sizes[i]
		var frames: int = sheet.frame_counts[i]
		var flat: PackedInt32Array = sheet.packed_regions[i]
		var grid := Image.create_empty(cell * frames, cell * sheet.directions, false, Image.FORMAT_RGBA8)
		for k in sheet.directions * frames:
			var e := flat.slice(k * 6, k * 6 + 6)  # [x, y, w, h, 칸 안 ox, oy]; 빈 칸은 1×1 투명 자리
			var at := Vector2i((k % frames) * cell + e[4], (k / frames) * cell + e[5])
			grid.blit_rect(src, Rect2i(e[0], e[1], e[2], e[3]), at)
		grid.save_png(png)
	var text := FileAccess.get_file_as_string(tres_path)
	text = RegEx.create_from_string("(?m)^(packed_regions|cell_sizes|packed_pad) = .*\\r?\\n?").sub(text, "", true)
	var f := FileAccess.open(tres_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("[pack] 되돌림 pad %d < %d: %s" % [sheet.packed_pad, pad, tres_path])
	return true


## 시트 하나를 담는다: [전 화소 수, 뒤 화소 수] (건너뛰면 빈 배열).
static func pack(tres_path: String, pad: int) -> Array:
	var text := FileAccess.get_file_as_string(tres_path)
	if not text.contains("texture_paths = ") or text.contains("packed_regions = "):
		return []
	var sheet := ResourceLoader.load(tres_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SpriteSheetSet  # 되돌린 직후 캐시 말고 새로
	var regions := PackedStringArray()
	var cells := PackedStringArray()
	var before := 0
	var after := 0
	var outs: Array = []
	for i in sheet.texture_paths.size():
		var png: String = sheet.texture_paths[i]
		var img := Image.load_from_file(ProjectSettings.globalize_path(png))
		img.convert(Image.FORMAT_RGBA8)
		var cell := maxi(sheet.frame_size, img.get_height() / sheet.directions)
		var out := pack_image(img, cell, sheet.directions, sheet.frame_counts[i], pad)
		outs.append([png, out[0]])
		regions.append("PackedInt32Array(%s)" % ", ".join(Array(out[1]).map(func(v: int) -> String: return str(v))))
		cells.append(str(cell))
		before += img.get_width() * img.get_height()
		after += (out[0] as Image).get_width() * (out[0] as Image).get_height()
	if after > before * MIN_GAIN:  # 칸을 이미 꽉 채운 시트(큰 우두머리)는 담아도 안 준다: 격자 그대로 (셰이더 칸 막기는 시트 단위라 섞지 않음)
		print("[pack] 그대로 (줄지 않음 %.0f%%): %s" % [100.0 * after / maxf(before, 1), tres_path])
		return []
	for o in outs:
		(o[1] as Image).save_png(ProjectSettings.globalize_path(o[0]))
	var line := RegEx.create_from_string("(?m)^texture_paths = .*$").search(text)
	var nl := "\r\n" if text.contains("\r\n") else "\n"
	var add := "%spacked_regions = Array[PackedInt32Array]([%s])%scell_sizes = PackedInt32Array(%s)%spacked_pad = %d" % [
		nl, ", ".join(regions), nl, ", ".join(cells), nl, pad]
	text = text.substr(0, line.get_end()) + add + text.substr(line.get_end())
	var f := FileAccess.open(tres_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return [before, after]


## [담은 Image, 방향×프레임 차례의 x, y, w, h, ox, oy]. 조각 = 그림 경계 + pad (칸 안으로 자름), 줄줄이(높은 것부터) GAP 띄워.
static func pack_image(img: Image, cell: int, dirs: int, frames: int, pad: int) -> Array:
	var rects: Array = []  # [방향, 프레임, 칸 안 Rect2i, 둘레 빈자리 Rect2i(왼·위·오른·아래 px)]
	var area := 0
	var widest := 1
	for d in dirs:
		for f in frames:
			var used := img.get_region(Rect2i(f * cell, d * cell, cell, cell)).get_used_rect()
			if used.size == Vector2i.ZERO:
				rects.append([d, f, Rect2i(), Rect2i()])
				continue
			var r := Rect2i(used.position - Vector2i(pad, pad), used.size + Vector2i(pad, pad) * 2).intersection(Rect2i(0, 0, cell, cell))
			# 칸 가장자리에서 잘린 쪽은 조각 밖에 그만큼 빈자리를 더 둔다: 셰이더가 조각 밖으로 pad까지 읽어도 옆 조각에 닿지 않게
			# (격자 시트는 칸 밖을 읽지 않았다 = 0). 안 잘린 쪽은 조각 안 여유로 충분.
			var res := Rect2i(pad - (used.position.x - r.position.x), pad - (used.position.y - r.position.y),
				pad - (r.end.x - used.end.x), pad - (r.end.y - used.end.y))
			rects.append([d, f, r, res])
			var fw := r.size.x + res.position.x + res.size.x
			var fh := r.size.y + res.position.y + res.size.y
			area += fw * fh
			widest = maxi(widest, fw)
	var width := _up4(maxi(widest + GAP * 2, int(sqrt(area * 1.15))))  # 4의 배수 (압축 칸 단위에 맞춰 둠, 검토)
	var order := range(rects.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _foot(rects[a]).y > _foot(rects[b]).y)
	var at := {}
	var x := GAP
	var y := GAP
	var row_h := 0
	for k: int in order:
		var r: Rect2i = rects[k][2]
		if r.size == Vector2i.ZERO:
			continue
		var foot := _foot(rects[k])
		if x + foot.x + GAP > width:
			x = GAP
			y += row_h + GAP
			row_h = 0
		var res: Rect2i = rects[k][3]
		at[k] = Vector2i(x + res.position.x, y + res.position.y)  # 조각 자리 = 빈자리 안쪽
		x += foot.x + GAP
		row_h = maxi(row_h, foot.y)
	var out := Image.create_empty(width, _up4(maxi(y + row_h + GAP, 1)), false, Image.FORMAT_RGBA8)
	var flat := PackedInt32Array()
	for k in rects.size():
		var d: int = rects[k][0]
		var f: int = rects[k][1]
		var r: Rect2i = rects[k][2]
		if not at.has(k):  # 빈 칸: 비어 있는 왼쪽 위 1×1 (0×0이면 엔진이 그림 전체로 본다, 검토)
			flat.append_array([0, 0, 1, 1, 0, 0])
			continue
		var p: Vector2i = at[k]
		out.blit_rect(img, Rect2i(f * cell + r.position.x, d * cell + r.position.y, r.size.x, r.size.y), p)
		flat.append_array([p.x, p.y, r.size.x, r.size.y, r.position.x, r.position.y])
	return [out, flat]


static func _up4(v: int) -> int:
	return (v + 3) / 4 * 4


## 조각이 차지하는 크기 (조각 + 둘레 빈자리).
static func _foot(e: Array) -> Vector2i:
	var r: Rect2i = e[2]
	var res: Rect2i = e[3]
	return r.size + res.position + res.size
