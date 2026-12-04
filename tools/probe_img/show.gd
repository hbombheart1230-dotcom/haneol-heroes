extends SceneTree
## 만든 비교 그림을 그림 검사가 보게 출력 폴더로 옮긴다 (탐침, 합치지 말 것).


func _initialize() -> void:
	var img := Image.load_from_file("res://tools/probe_img/sheet.png")
	img.save_png(OS.get_cmdline_user_args()[0] + "/shield_north_sheet.png")
	quit()
