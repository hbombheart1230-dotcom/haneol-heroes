extends SceneTree
## 공격마다 치기 전에 무엇이 언제 보이고 들리나 (12-25 메인): 열두 전장의 졸병·정예·중장·대장 공격 자료를 난이도 셋으로 훑어 한 줄씩.
## 돌리기: gdunit.yml scripts=res://tools/probe/tell_cues.gd
## 줄: [tell-cue] 난이도|전장|적|급|기술|종류|앞 틈|예고 초|바닥|과녁|표시|몸|번쩍 초|소리|이음|피해
## 앞 틈 = 이어치기면 앞 타 뒤 이 예고가 열릴 때까지. 바닥 = 처음부터·늦게 뜨는 때(치기 몇 초 전)·없음. 몸 = 보임·숨음(뛰기·땅굴)·없음.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400", "chochungdo",
	"chochungdo2_garden", "mukpodo_garden", "gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443"]
var _seen := {}
var _bank: SoundBank


func _initialize() -> void:
	_bank = load("res://data/audio/sfx_bank.tres")
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		for mode in 3:
			for e in _enemies(st, mode):
				_enemy(id, e, mode)
	print("[tell-cue] done %d" % _seen.size())
	quit(0)


func _enemies(st: StageTheme, mode: int) -> Array:
	var out: Array = []
	var put := func(e: EnemyData) -> void:
		if e and not out.has(e):
			out.append(e)
	for e in st.spawn_table:
		put.call(e)
	put.call(st.elite)
	for w in st.waves.waves:
		for e in w.enemies + w.elite_group:
			put.call(e)
		for f in w.formations + w.smarts_formations:
			if f:
				put.call(f.member)
	if st.boss:
		var b := BossLevels.apply(st.boss, mode)
		put.call(b)
		for ph in b.phases:
			if ph:
				for e in ph.summon:
					put.call(e)
	return out


func _enemy(stage: String, e: EnemyData, mode: int) -> void:
	var list: Array = []
	_collect(e, list, {}, 0)
	for a: EnemyAttackData in list:
		var gap := 0.0
		var link := 0
		var shown := false  # 바로 앞 디버프 기술이 다음 예고를 보이게 둠 (BossDebuff.keeps_tell)
		while a and link < 6:
			_attack(stage, e, a, mode, gap, link, shown)
			gap = a.follow_gap
			shown = a.debuff != null and a.debuff.follow_shown
			a = a.follow_up if a.follow_min_level <= mode else null
			link += 1


## 적 자료에 든 공격 모두 (물결·단계·뽑기 묶음·필살 틀까지, 다른 적 자료로는 안 들어감).
func _collect(r: Resource, out: Array, done: Dictionary, depth: int) -> void:
	if r == null or done.has(r) or depth > 4:
		return
	done[r] = true
	for p in r.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = r.get(p["name"])
		for x: Variant in (v if v is Array else [v]):
			if x is EnemyAttackData:
				if not out.has(x):
					out.append(x)
			elif x is Resource and not (x is EnemyData or x is Texture or x is Script or x is AudioStream):
				_collect(x, out, done, depth + 1)


func _attack(stage: String, e: EnemyData, a: EnemyAttackData, mode: int, gap: float, link: int, shown := false) -> void:
	var ts := TellShowData.get_default()
	var name := BossMoveTally.key_of(a)
	var key := "%d|%s|%s|%s|%d|%.2f" % [mode, stage, e.id, name, link, a.windup]
	if _seen.has(key):
		return
	_seen[key] = true
	var floor := "처음부터"
	if not ts.keeps_floor(a) and not shown and (a.marks != null or BossMark.flanks_for(e.boss_feel, a) == null):  # 양옆 띠가 깔리는 줄은 처음부터
		match ts.mode_for(mode):
			TellShowData.Mode.NONE:
				floor = "없음"
			TellShowData.Mode.LATE:
				floor = "%.2f" % minf(ts.late_window, a.windup)
	var target := mode == 2 and floor == "없음" and a.kind == EnemyAttackData.Kind.SLAM and a.radius > 0.0
	var own := ts.windup_sfx_for(a, mode)
	var snd := own if own != &"" else EnemyActions.sfx_for(a, true)
	var sheet := e.sprite_sheet
	var body := "숨음" if a.leap else ("보임" if a.live_anim != &"" or (sheet and sheet.anim_names.has(String(a.anim))) else "없음")
	print("[tell-cue] %d|%s|%s|%s|%s|%s|%.2f|%.2f|%s|%s|%s|%s|%.2f|%s|%d|%d" % [mode, stage, e.id,
		"대장" if e.is_boss else ("정예" if e.is_elite else "졸병"), name, EnemyAttackData.Kind.find_key(a.kind), gap, a.windup, floor,
		"과녁" if target else "-", "표시" if a.marks else "-", body,
		minf(ts.flash_time_for(mode, Enemy.ai_data().strike_flash_time), a.windup),
		String(snd) if snd != &"" and _bank.has(snd) else "없음", link, a.damage])
