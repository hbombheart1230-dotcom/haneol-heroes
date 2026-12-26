extends GdUnitTestSuite
## 진짜 판 자동 조작(-s)에서 영웅이 쓰러지면 판이 끝난다. -s 실행은 autoload를 등록하기 전에 스크립트를 컴파일해,
## 게임 코드가 autoload 이름을 직접 쓰면 판 연결(main_wiring)이 끊겨 hp 0인데 TIMEOUT이 됐다 (2026-12-04, 998a72dd).
## 따로 띄운 Godot이 필요해 sim 줄. 피하지 않는 봇(놓침 100%)·지옥이라 반드시 진다.
## HH_BOT=plain: 12-24부터 tools/sim/ 재기는 손 이름이 없으면 거절한다 (BotHands.allowed). 이 시험은 손 봇이 아니라 옛 봇 길
## (놓침 100%)로 판 끝 연결만 보므로 옛 봇 이름 plain을 적는다 — 빈 값이면 판을 돌리지 않고 REFUSED로 끝난다.

const ENV := {
	"HH_AP_STAGE": "hansan_1592", "HH_AP_DIFFICULTY": "hell", "HH_AP_SEEDS": "11", "HH_AP_MISS": "1.0", "HH_AP_LIMIT": "240",
	"HH_BOT": "plain", "HH_BOT_LIST": "",
}


func test_hero_down_ends_the_run(timeout := 600000) -> void:
	var old := {}
	for k: String in ENV:
		old[k] = OS.get_environment(k)
		OS.set_environment(k, ENV[k])
	var args := PackedStringArray(["--headless", "--fixed-fps", "240", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tools/sim/game_autopilot.gd"])
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	for k: String in ENV:
		if old[k] == "":
			OS.unset_environment(k)
		else:
			OS.set_environment(k, old[k])
	var log := "".join(out)
	var run := ""
	for l in log.split("\n"):
		if l.begins_with("[vs-game] hansan_1592/"):
			run = l.strip_edges()
	print(run)
	assert_bool(log.contains("SCRIPT ERROR")).override_failure_message(log.right(6000)).is_false()
	assert_str(run).override_failure_message(log.right(6000)).contains(": LOSE ")
	assert_int(code).override_failure_message(log.right(6000)).is_equal(0)
