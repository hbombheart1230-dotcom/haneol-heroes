extends RefCounted
## 영상 촬영에서만: 실제 시각을 재는 그림(기술 컷인·대장 등장·군기·떨림…)도 찍힌 칸의 속도로 흐르게 한다.
## 그리기가 느린 러너에서 실제 시각을 쓰면 컷인이 영상에선 한두 칸 만에 지나간다. GameTime.film_ms는 도구가 물리 틱마다 올린다.
## 게임 파일은 그대로, 이 프로세스 안에서만 Time.get_ticks_msec()를 GameTime.now_ms()로 읽는다 (store_look.gd와 같은 길).
## 싸움 장면을 만들기 전에 부른다. 새로 실제 시각을 재는 그림이 생기면 아래 표에 한 줄 더한다.

const FILES := ["art/pilsal_seal_art", "combat/boss_flag", "combat/enemy_art", "combat/enemy_sprite", "combat/enemy_status_art",
	"combat/fight_clock", "combat/stop_shake", "data/voice_data", "fx/big_moment", "fx/boss_armor_fx", "fx/boss_guard_tether",
	"fx/feedback_audio", "fx/foe_pair_look", "fx/frenzy_roar_motion", "fx/guard_icon", "fx/head_mark", "fx/impact_extras", "fx/impact_fx",
	"fx/look_tier", "fx/skill_cutin", "fx/stage_look_fx", "player/player_view"]
const FIRST := 10000  ## 판 시계(game_autopilot._wall_ms)의 첫 값: 앞뒤로 튀지 않게 여기서 시작


static func apply() -> void:
	GameTime.film_ms = FIRST
	var bad := PackedStringArray()
	for f: String in FILES:
		var s := load("res://scripts/%s.gd" % f) as GDScript
		if s == null or not s.source_code.contains("Time.get_ticks_msec()"):
			bad.append(f + "(없음)")
			continue
		s.source_code = s.source_code.replace("Time.get_ticks_msec()", "GameTime.now_ms()")
		var err := s.reload(true)
		if err != OK:
			bad.append("%s(%d)" % [f, err])
	print("[store] film clock: %d files, bad %s" % [FILES.size(), str(bad)])
