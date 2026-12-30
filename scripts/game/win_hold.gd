class_name WinHold
extends RefCounted
## 마지막 대장이 쓰러진 순간 이김을 먼저 저장해 둔다 (출시 검토 12-25): 처치 연출과 승리 동작 5초쯤 사이에 전장을 나가거나
## 앱이 꺼지면 이긴 판이 사라졌다. 판 끝 기록(RunEnd.record)이 오면 이 도중 기록을 없던 것으로 되돌리고 처음부터 적는다:
## 두 번 세지 않고, 결과 화면의 '처음 이김'·칭호·새 영웅 줄도 예전과 같다. 연출 중에 영웅이 쓰러져 진 판이 되면 진 것만 남는다.
## 곁 모드(끝없는 싸움·적장 사냥)는 제 도중 기록(SideMode.checkpoint)이 따로 있어 여기서 하지 않는다.

## 이긴 판이 바꾸는 GameSettings 칸 (RunEnd.record가 고치는 것 모두).
const KEYS: Array[StringName] = [&"cleared_stages", &"hero_cleared", &"hero_clears", &"level_cleared", &"stage_records", &"run_records",
	&"lesson_heroes", &"lesson_skip_wins", &"heroes_all_open", &"hero_unlock_pending"]

static var _run := 0  # 도중 기록을 남긴 판 (Main 번호, 0 = 없음)
static var _before := {}


## 대장이 막 쓰러졌다: 이긴 것으로 적고 저장한다 (판은 아직 진행 중). 한 판에 한 번.
static func take(main: Node) -> void:
	var st: StageTheme = main.run_config.stage if main.run_config else null
	var player: Player = main.player
	var hero: HeroData = player.hero if player else null
	if st == null or hero == null or held(main) or player.is_dead() or not main.state.is_playing() \
			or BossRush.on() or SideMode.of(main) != &"":
		return
	if player.late.fatal():  # 죽는 한 대를 쥔 채 (LateDodge 창): 아직 이긴 판이 아니다. 그 한 대를 내닫기로 피했을 때 적는다
		var later := WinHold.take.bind(main)
		if not player.hurt_undone.is_connected(later):
			player.hurt_undone.connect(later, CONNECT_ONE_SHOT)
		return
	var gs: Script = GameSettings
	_before = {}
	for k in KEYS:  # 원래 것은 그대로 치워 두고 사본에 적는다
		var v: Variant = gs.get(k)
		_before[k] = v
		if v is Dictionary:
			gs.set(k, (v as Dictionary).duplicate(true))
		elif v is PackedStringArray:
			gs.set(k, (v as PackedStringArray).duplicate())
	_run = main.get_instance_id()
	RunEnd.mark_win(main, hero, st.id)
	GameSettings.save_settings()


static func held(main: Node) -> bool:
	return _run != 0 and _run == main.get_instance_id()


## 판 끝 기록 직전: 이 판의 도중 기록을 되돌린다 (저장은 판 끝 기록이 한다).
static func put_back(main: Node) -> void:
	if not held(main):
		return
	var gs: Script = GameSettings
	for k in KEYS:
		gs.set(k, _before[k])
	_run = 0
	_before = {}
