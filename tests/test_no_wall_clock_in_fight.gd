extends GdUnitTestSuite
## 싸움 코드에 SceneTree 타이머·실제 벽시계를 새로 쓰면 잡는다 (메인 채택 규칙, build/plan/sim_parity_12-03.md 4절).
## 시뮬은 판 시각을 손으로 굴려 SceneTree 타이머가 판 동안 안 돌고, 실제 시각은 판 시각과 다르게 흐른다 — 같은 일이 세 번 났다
## (중간 우두머리 늦은 솟아오름, 순신 겹물결, 만주 벽꽝 묶음) + 짝패 시계. 대신 쓸 것: TickDelay.after (몇 초 뒤 한 번),
## EnemyAttack.now_sec() / GameTime (시계), 틱으로 센 시간.
## 그림·소리·UI(scripts/fx·scripts/ui)는 판 결과에 안 닿아 그대로 둔다. 그 밖은 아래 목록만 (까닭 적음).

const PATTERNS := ["create_timer(", "Time.get_ticks"]
const FREE_DIRS := ["res://scripts/fx/", "res://scripts/ui/"]
## 판 결과에 안 닿거나, 시계 자체이거나, 알고 두는 것 (sim_parity_gaps_12-03 표 번호).
const ALLOWED := {
	"res://scripts/input/touch_log.gd": "시험판 손가락 기록의 프레임 시간·파일 이름 (읽기만, 판 결과에 안 닿음, 12-23)",
	"res://scripts/combat/boss_flag.gd": "막는 상태 맞음 먹 획 간격 (그림만, 시뮬 시계가 있으면 안 탐)",
	"res://scripts/combat/survival_spawn.gd": "끝없는 싸움 졸병 하나 세우는 데 든 시간 재기 (재기 기록 SurvivalQueue.spawn_us만, 판 결과에 안 닿음, 12-22)",
	"res://scripts/combat/boss_staging.gd": "처치 연출 끝 (연출, 시뮬은 판이 끝남)",
	"res://scripts/combat/stop_shake.gd": "큰 순간 멈춤 떨림 — 몸 그림 offset만 (판정·자리 그대로), 시뮬 시계가 있으면 안 탐 (12-17)",
	"res://scripts/combat/enemy_art.gd": "그림 흔들림",
	"res://scripts/combat/enemy_sprite.gd": "그림",
	"res://scripts/art/pilsal_seal_art.gd": "모용희 얼음 도장 숨쉬기 그림 (12-17, 판 결과에 안 닿음)",
	"res://scripts/combat/enemy_status_art.gd": "그림",
	"res://scripts/combat/fight_clock.gd": "시계 자체 (판이 없을 때·판이 붙는 순간만 실제 시각)",
	"res://scripts/data/voice_data.gd": "소리",
	"res://scripts/store/play_purchase_backend.gd": "구매 확인 다시 시도 간격 (싸움 밖, 판 결과에 안 닿음; Google 기한이 실제 시간이라 실제 시각·ignore_time_scale이 맞음, 12-20)",
	"res://scripts/game/frame_log.gd": "기록",
	"res://scripts/game/frame_log_tally.gd": "진동·소리 셈의 마지막 진동 때 (FrameLog 기록만, 읽기만, 판 결과에 안 닿음, 39)",
	"res://scripts/game/frame_log_extra.gd": "느린 틀 기록 칸의 틀 시간·첫 사용 창 (화면 있는 시험판만 붙음, 읽기만, 판 결과에 안 닿음, 12-28)",
	"res://scripts/game/frame_log_probe.gd": "위 기록 칸의 틀·물리 틱 시간 재기 (기록만, 12-28)",
	"res://scripts/data/frame_cap.gd": "그리기 상한 걸림·풀림 기록 줄의 시각 (판정·시뮬 안 닿음, 12-23)",
	"res://scripts/data/frame_cap_watch.gd": "화면 주사율을 실제 시간 간격으로 다시 보는 것 (그리기 상한만, 판 결과 안 닿음, 12-23)",
	"res://scripts/game/focus_watch.gd": "창 초점을 실제 0.2초마다 보기 (멈춤만, 안드로이드에서만 붙음, 판 결과에 안 닿음, 12-25)",
	"res://scripts/game/earphone_watch.gd": "이어폰이 빠졌나 실제 1초마다 보기 (소리·멈춤만, 안드로이드에서만 붙음, 12-24)",
	"res://scripts/game/screen_awake.gd": "화면 꺼짐 막기를 멈춘 뒤 5초 더 두는 실제 시간 (폰 화면만, 판 결과에 안 닿음, 12-24)",
	"res://scripts/game/hit_record_log.gd": "맞은 기록 파일 이름 (시험판만, 판 결과에 안 닿음)",
	"res://scripts/game/run_end.gd": "결과 화면 기술 모습 줄이 떠오르는 그림 시각 (look_at_ms, 판이 끝난 뒤)",
	"res://scripts/game/game_time.gd": "시계 자체 (clock이 비면 실제 시각)",
	"res://scripts/input/pause_touch_log.gd": "광폭 멈춤 동안 온 누름·뗌의 순서 시각 (나무 멈춤 중 입력 기록, 판정·피해 안 닿음)",
	"res://scripts/heroes/yi_sun_sin/haeil_cut.gd": "해일 가득 놓기 슬로를 멈춤(full_release_stop) 뒤에 거는 연출 타이머 — 멈춤 동안 게임 시간이 거의 안 흘러 실제 시각, 판정·피해 안 닿음 (시뮬은 hit_stop 꺼서 안 탐)",
	"res://scripts/input/touch_controller.gd": "입력 (사람 손가락 시각)",
	"res://scripts/player/player_view.gd": "그림 (가벼운 맞음 흰 번쩍임 끝 시각, 판 결과에 안 닿음)",
	"res://scripts/player/dash_style_runner.gd": "시계 자체 (clock이 비면 실제 시각)",
	"res://scripts/skills/charge_view.gd": "그림",
	"res://scripts/skills/finisher_bite.gd": "마무리 멈춤 풀기 (시뮬은 멈춤 끔)",
	"res://scripts/skills/skill_caster.gd": "기술 제스처 시각 (#10, 자동 조작은 '실제 × K'로 바꿈)",
	"res://scripts/skills/skill_hit_stop.gd": "멈춤 풀기 (시뮬은 멈춤 끔)",
	"res://scripts/heroes/yi_sun_sin/yi_crescent_fx.gd": "칼바람 줄을 막 그은 뒤 적 밑 층으로 내리는 그림 시각 (z_index만, 판 결과에 안 닿음, 12-28)",
	"res://scripts/world/floor_spread.gd": "바닥 셰이더 미리 그리기 노드를 0.2초 뒤 지움 (그림만, 판 결과에 안 닿음, 12-28)",
}
## 그림·UI라도 게임 빠르기를 바꾸는 파일은 실제 시각을 못 쓴다 (12-26: skill_cutin이 8초 간격을 실제 시각으로 재고 게임을 느리게 해
## 광개토 만주 시뮬 24판 중 10판이 같은 씨앗인데 갈렸다. 그림이라고 통째로 빼 줘서 못 잡았다).
const SPEED := ["GameTime.stop(", "GameTime.stop_world(", "GameTime.set_base(", "Engine.time_scale ="]
const WALL := "Time.get_"
## 알고 두는 것: [실제 시각을 쓰는 줄 수, 까닭]. 줄이 늘거나 줄면 다시 보고 고친다.
const SPEED_OK := {
	"res://scripts/fx/skill_cutin.gd": [3, "폰에서는 실제 8초가 맞음. 시뮬은 ApCutinClock이 간격을 판 시계로 바꿔 줌, 나머지 두 줄은 그림 진행"],
	"res://scripts/fx/impact_fx.gd": [1, "반격·뒤치기 글자 사이만 (hit_label). 느려짐(heavy_slow)은 다른 함수이고 간격을 안 봄"],
	"res://scripts/ui/boss_intro_card.gd": [1, "카드 그림 진행만 (느려짐은 카드가 뜰 때 늘 한 번)"],
}


func test_fight_code_has_no_new_wall_clock() -> void:
	var bad: Array = []
	for path in _scripts("res://scripts/"):
		if ALLOWED.has(path) or FREE_DIRS.any(func(d: String) -> bool: return path.begins_with(d)):
			continue
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code := line.split("#", true, 1)[0]
			for p in PATTERNS:
				if code.contains(p):
					bad.append("%s: %s" % [path, line.strip_edges()])
	assert_array(bad).override_failure_message("싸움 코드에 SceneTree 타이머·실제 시각 — TickDelay.after / EnemyAttack.now_sec()를 쓰거나, 판 결과에 안 닿으면 ALLOWED에 까닭과 함께:\n%s" % "\n".join(bad)).is_empty()


func test_speed_changers_do_not_read_the_wall_clock() -> void:
	var bad: Array = []
	var seen := 0
	for dir: String in FREE_DIRS:
		for path in _scripts(dir):
			var src := FileAccess.get_file_as_string(path)
			seen += 1 if changes_speed(src) else 0
			var n := wall_lines(src) if changes_speed(src) else 0
			var ok: int = SPEED_OK[path][0] if SPEED_OK.has(path) else 0
			if n != ok:
				bad.append("%s: 실제 시각 %d줄 (알고 두는 것 %d줄)" % [path, n, ok])
	assert_int(seen).is_greater(SPEED_OK.size())  # 찾는 말이 낡아 아무것도 안 보는 일이 없게
	assert_array(bad).override_failure_message("게임 빠르기를 바꾸는 그림·UI 파일의 실제 시각 — GameTime.now_ms()를 쓰거나, 싸움에 안 닿으면 SPEED_OK에 까닭과 함께:\n%s" % "\n".join(bad)).is_empty()


## 잣대 자체: 컷인 같은 파일은 잡고, 멈춤만 걸거나 시각만 읽거나 주석에만 있으면 안 잡는다.
func test_the_speed_check_catches_a_cutin() -> void:
	var stop := "\tGameTime.stop(tree, 0.2)\n"
	assert_bool(changes_speed(stop)).is_true()
	assert_int(wall_lines("\tvar now := Time.get_ticks_msec()\n" + stop)).is_equal(1)
	assert_int(wall_lines("\tvar now := GameTime.now_ms()  # Time.get_ticks_msec 아님\n" + stop)).is_equal(0)
	assert_bool(changes_speed("\tvar now := Time.get_ticks_msec()  # GameTime.stop( 아님\n")).is_false()


static func changes_speed(src: String) -> bool:
	return _code(src).any(func(c: String) -> bool: return SPEED.any(func(k: String) -> bool: return c.contains(k)))


static func wall_lines(src: String) -> int:
	return _code(src).filter(func(c: String) -> bool: return c.contains(WALL)).size()


static func _code(src: String) -> Array:
	return Array(src.split("\n")).map(func(l: String) -> String: return l.split("#", true, 1)[0])


## 목록이 낡지 않게: 목록에 있는데 더는 안 쓰는 파일은 빼라고 알린다.
func test_allowed_list_is_current() -> void:
	var stale: Array = []
	for path: String in ALLOWED:
		var src := FileAccess.get_file_as_string(path)
		var used := false
		for line in src.split("\n"):
			var code := line.split("#", true, 1)[0]
			for p in PATTERNS:
				used = used or code.contains(p)
		if not used:
			stale.append(path)
	assert_array(stale).override_failure_message("더는 안 쓰니 ALLOWED에서 빼기: %s" % str(stale)).is_empty()


func _scripts(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + f)
	for sub in d.get_directories():
		out.append_array(_scripts(dir + sub + "/"))
	return out
