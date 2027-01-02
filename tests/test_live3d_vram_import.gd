extends GdUnitTestSuite
## 3D 적 텍스처 VRAM 압축 지킴이 (12-15, docs/research/apk_size.md "3D 적 텍스처 VRAM 압축").
## 적·대장·정예·중장 모델 텍스처(assets/live3d/<적>/albedo.png)는 VRAM 압축(휴대폰 ETC2) + 밉맵.
## ASTC 4x4(high_quality)는 APK가 55MiB만 줄어(무손실과 크기 비슷) ETC2로 (APK −223MiB, 근접 비교 차이 안 보임).
## 창·나팔 소품(props)도 12-24부터 같다 (메모리 256MB → 약 41MB, 4GB 폰). 칼은 확대하면 날에 옅은 분홍이 비쳐 무손실로 남긴다. 영웅 모델은 건드리지 않는다. 압축 차이가 눈에 보인 모델만 KEEP_LOSSLESS에 적어 무손실로 남긴다.

const LIVE3D := "res://assets/live3d"
const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]
const NOT_MODELS := ["props"]
## 압축하면 차이가 눈에 보여 무손실로 남긴 적 모델 폴더 (비교판 결과).
const KEEP_LOSSLESS: Array[String] = []
const MODE_VRAM := 2
## 영웅 텍스처는 20.7 그대로 (손실 WebP).
const HERO_MODE := 1


func _params(import_path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	assert_int(cfg.load(import_path)).is_equal(OK)
	return {
		"mode": int(cfg.get_value("params", "compress/mode", -1)),
		"hq": bool(cfg.get_value("params", "compress/high_quality", false)),
		"mips": bool(cfg.get_value("params", "mipmaps/generate", false)),
	}


func _enemy_dirs() -> PackedStringArray:
	var out := PackedStringArray()
	for d in DirAccess.get_directories_at(LIVE3D):
		if d in HEROES or d in NOT_MODELS:
			continue
		if FileAccess.file_exists(LIVE3D.path_join(d).path_join("albedo.png.import")):
			out.append(d)
	return out


func test_mobile_vram_formats_are_imported() -> void:
	assert_bool(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc"))).is_true()


func test_enemy_model_textures_use_etc2_with_mipmaps() -> void:
	var dirs := _enemy_dirs()
	assert_int(dirs.size()).is_greater(50)
	for d in dirs:
		var p := _params(LIVE3D.path_join(d).path_join("albedo.png.import"))
		assert_bool(p["mips"]).override_failure_message("%s: 밉맵 꺼짐" % d).is_true()
		if d in KEEP_LOSSLESS:
			assert_int(p["mode"]).override_failure_message("%s: 무손실로 남기기로 함" % d).is_equal(0)
			continue
		assert_int(p["mode"]).override_failure_message("%s: VRAM 압축 아님" % d).is_equal(MODE_VRAM)
		assert_bool(p["hq"]).override_failure_message("%s: 휴대폰 ETC2 아님 (high_quality = ASTC 4x4, 크기 거의 그대로)" % d).is_false()


func test_hero_model_textures_are_untouched() -> void:
	for h in HEROES:
		var path := LIVE3D.path_join(h).path_join("albedo.png.import")
		if FileAccess.file_exists(path):
			assert_int(_params(path)["mode"]).override_failure_message("%s: 영웅은 이번에 그대로 (손실 WebP)" % h).is_equal(HERO_MODE)


## 소품 그림 (칼·창·나팔): 하나라도 압축이 빠지면 4096 그림 한 장이 폰에서 64MB를 쥔다.
func test_prop_textures_use_etc2_with_mipmaps() -> void:
	var n := 0
	for f in DirAccess.get_files_at(LIVE3D.path_join("props")):
		if not f.ends_with(".jpg.import"):
			continue
		n += 1
		var p := _params(LIVE3D.path_join("props").path_join(f))
		if f == "katana_albedo.jpg.import":
			assert_int(p["mode"]).is_equal(0)
			continue
		assert_int(p["mode"]).override_failure_message("%s: VRAM 압축 아님" % f).is_equal(MODE_VRAM)
		assert_bool(p["mips"]).override_failure_message("%s: 밉맵 꺼짐" % f).is_true()
		assert_bool(p["hq"]).override_failure_message("%s: 휴대폰 ETC2 아님" % f).is_false()
	assert_int(n).is_equal(8)


## 소품은 화면에서 작다 (창 한 자루가 수백 픽셀): 가로세로 1024까지만 (용량 2027-01-02, 33MB → 6MB. 게임 화면 크기로 견줘 차이 48dB 이상).
func test_prop_textures_are_capped() -> void:
	for f in DirAccess.get_files_at(LIVE3D.path_join("props")):
		if f.ends_with(".jpg.import"):
			var cfg := ConfigFile.new()
			assert_int(cfg.load(LIVE3D.path_join("props").path_join(f))).is_equal(OK)
			assert_int(int(cfg.get_value("params", "process/size_limit", 0))).override_failure_message("%s: 1024로 줄이지 않음" % f).is_equal(1024)
