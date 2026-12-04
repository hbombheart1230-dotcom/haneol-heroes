extends SceneTree
## 클라우드(capture.yml)에서 벤치를 헤드리스 + --fixed-fps 60로 다시 띄운다 (capture.yml은 창 모드·소프트웨어 그림이라
## 그대로 돌리면 프레임마다 게임 시간이 달라져 판끼리 비교가 안 된다). 게임에는 안 들어간다.
## args: run=bench_bossfight|bench_scenes 그다음은 그 스크립트 인자 그대로 (out={OUT}/이름 등).

const ALLOWED := ["bench_bossfight", "bench_scenes"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var run := "bench_bossfight"
	var rest := PackedStringArray()
	for a in args:
		if a.begins_with("run="):
			run = a.substr(4)
		else:
			rest.append(a)
	if not ALLOWED.has(run):
		push_error("[spawn] 모르는 벤치: %s" % run)
		quit(1)
		return
	var cmd := PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tools/bench/%s.gd" % run, "--"])
	cmd.append_array(rest)
	print("[spawn] %s" % " ".join(cmd))
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), cmd, out, true)
	for o in out:
		for line in String(o).split("\n"):
			if line.begins_with("[bench]") or line.begins_with("[spike]") or line.contains("SCRIPT ERROR"):
				print(line)
	print("[spawn] exit %d" % code)
	quit(code)
