extends SceneTree
## 대장 기술 효과 시간 흐름 판 + 그리기 비용 (12-15 와키 → 대장 효과 틀 BossFxFrame): 그 무대에 대장을 세우고 영웅(무적, 멈춤)을
## 앞에 둔 채 이름난 기술(+큰 박자)을 한 번씩 시켜, 친 순간부터 TIMES초마다 한 장씩 찍고 친 뒤 1.8초 동안 그리기 호출·도형 수를 잰다.
## 난이도 mode (0 보통 · 1 어려움 · 2 지옥): 효과 등급(SkillGrowthData.mode → BossFxFrame.tier)과, 어려움·지옥이면 그 판의 뽑기 기술.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_fx_board.gd -- <out> <무대 id> <대장 .tres> [mode] [fx 경로]
## 결과: <out>/m<n>.png (n = 기술 차례·TIMES 차례: m<기술>_<칸>), moves.txt (기술 이름), 줄: BOSSFX <기술> draws_avg <n> draws_max <n> ...
## fx 경로를 주면 그 벌(EnemyFxSet)을 걸어 찍는다 (전후 비교: 옛 벌을 임시 경로에 두고).
## 환경: HH_BOARD_SPOT = 영웅 거리(px, 거인은 몸 밖으로),
## HH_BOARD_LATE=1 = 찍는 때를 늦게까지 (0.05·0.3·0.6·1.0·1.5·2.1초 — 뒤 고리·자국이 늦게 오는 기술).
## HH_FLOW=0 = 흐름 섞기 끔. HH_BOARD_ONLY=<기술 이름 | resource_name | sub_resource id(M_hook 등)> = 그 기술만 (판의 기술 번호 0). HH_BOARD_CLIP=1 = 예고부터 2칸마다 한 장
## (<out>/clip<n>/f0000.png …, 30장/초 — ffmpeg로 영상; hit.txt = 친 순간의 칸 번호(60/초), 전후 판 element_pair_board.py). HH_BOARD_TAIL=<칸> = 친 뒤 칸 더, HH_BLADE_TRAIL=0 = 칼끝 붓 띠 끔,
## HH_FXVOL=1 = 기술마다 효과 볼륨·영웅 단계 대비 % 줄 (FXVOL, docs/fx_volume.md). HH_BOARD_GIANT=1 = 거인 변신 뒤 크기로 (GiantFormData look_mult·body_mult, 모용희 등 12-20).
## HH_BOARD_FAR=1 = 예고 직전 대장을 HH_BOARD_SPOT만큼 떨어뜨림 (30).
## HH_BOARD_ROOT=1 = 묶는 기술이면 치는 순간 정말 묶음 (30).
## HH_BOARD_READS=1 = 버릇 읽기 기술(traits의 habit_near/far_attack)과 그 이어치기(follow_up)도 찍음 (12-21).
##
## 주의 (12-25): 이 도구는 시계(GameTime.clock)를 묶어 같은 칸 = 같은 순간으로 만든다. 그런데 GameTime.clock이 묶이면 안 그리는 그림이 많아
## (시뮬에서 그림을 빼는 문), 그 기술은 옛 그림이 나온다. 여기서 점수를 매기거나 전후를 견주면 틀린다:
##   묵포공 그림 폭 접기(FoldPaper)·도토리 벼락(AcornFall) · 이만주 사냥 덫(쇠덫 TrapSnapFx)·도약의 얼음 송곳(IceSpikes) · 오이당 뛰어 덮치기의 벌·잎 줄(BeeStream) ·
##   디버프 기술 모두 (BossDebuff: 사슬·혀·올가미·젖은 바닥·눈보라·꿀·독풀·잡아 던지기) · 필살의 하늘과 답 그림.
## 이런 기술은 건너뛰고 "BOSSFX_OLD_PICTURE <기술> <까닭>"을 찍는다. HH_BOARD_ONLY로 그것만 부르면 실패(3)로 끝난다.
## 제대로 찍으려면 HH_BOARD_FREE=1 (시계를 안 묶음: 그림은 게임 그대로, 칸의 때는 실행마다 조금 다름) 또는 boss_debuff_clip.gd.

const TIMES := [0.05, 0.3, 0.6, 0.9, 1.2, 1.5]
const COST_FRAMES := 132
var _vol_keep: Node = null  # HH_FXVOL: 이 대장 말고 다른 적(졸병·소환)은 몸·예고 띠 모두 숨김
var times: Array = TIMES
const MAX_MOVES := 24
## 영웅 자리 (우두머리 기준): 대부분 기술이 닿는 앞.
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	var mode := int(a[3]) if a.size() > 3 else 0
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = mode
	if OS.get_environment("HH_FLOW") == "0":  # 흐름 섞기 끔 (방법 1만, 칸 넘김 비교)
		(load("res://data/vfx/flipbook/waki_gale.tres") as FlipbookData).flow = null
	if OS.get_environment("HH_BLADE_TRAIL") == "0":  # 칼끝 붓 띠 끔 (전후 비교)
		BladeTrailFx.enabled = false
	var clip := OS.get_environment("HH_BOARD_CLIP") == "1"
	var spot := SPOT
	if OS.get_environment("HH_BOARD_SPOT") != "":
		spot = Vector2(0, float(OS.get_environment("HH_BOARD_SPOT")))
	if OS.get_environment("HH_BOARD_LATE") == "1":
		times = [0.05, 0.3, 0.6, 1.0, 1.5, 2.1]
	if OS.get_environment("HH_BOARD_EARLY") == "1":  # 맞는 순간 (33)
		times = [0.05, 0.15, 0.3, 0.6]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]  # 처음 보는 이름: 같은 번호로 남은 옛 설정이 무대·영웅을 덮지 않게 (12-15)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	ShotFixed.pin(self, 5)  # 같은 칸 = 같은 순간 (지금/새로 짝, 12-21: seed(5)만으로는 실행마다 갈림)
	var free_clock := OS.get_environment("HH_BOARD_FREE") == "1"
	if free_clock:
		GameTime.clock = Callable()
	var refused := 0
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	for i in 240:
		await process_frame
	SkillGrowthData.mode = mode  # StageApply가 저장된 난이도(보통)로 덮어써 어려움 판도 보통 등급 그림이었다 (12-27)
	print("FXMODE %d" % SkillGrowthData.mode)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(boss_path) as EnemyData
	if a.size() > 4:
		d.attack_fx = load(a[4]) as EnemyFxSet
	if mode > 0:  # 그 난이도 판의 뽑기 기술·간판 기술 단계 (stage_apply와 같은 길)
		d = BossLevels.apply(BossDraw.apply(d, 7, -1, mode, mode), mode)
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	var gf := GiantForm.data_of(e)
	if OS.get_environment("HH_BOARD_GIANT") == "1" and gf:  # 변신 뒤 크기 (충격파·조짐 없이 크기만)
		e.art_mult *= gf.look_mult
		e.size_mult *= gf.body_mult
	for i in 150:
		await process_frame
	sp.active = false  # 부하 없이 (같은 장면 짝)
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅 평타 그림이 섞이지 않게 (와키 그림만)
	var at: Vector2 = e.global_position + spot
	if OS.get_environment("HH_FXVOL") == "1":  # 화면 고정 (흔들림이 바닥 전체를 효과로 세지 않게, 영웅 기준표와 같은 조건)
		for i in 2:
			player.global_position = at
			await process_frame
		FxVolumeMeter.freeze_view(main, at + ((e.global_position - at) * 0.5).limit_length(150.0))  # 대장과 영웅 가운데 (무대 끝 제한 풀고)
		FxVolumeMeter.hide_body(e)
		_vol_keep = e
	var idle: Array = []
	for i in 60:
		player.global_position = at
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	_print("idle", idle)
	var moves := _moves(e, d)
	var names := PackedStringArray()
	for m in moves:
		names.append(m[0])
	var fl := FileAccess.open(out.path_join("moves.txt"), FileAccess.WRITE)
	fl.store_string("\n".join(names))
	fl.close()
	var mi := -1
	for m in moves:
		mi += 1
		if m[1] == null:
			print("SKIP ", m[0])
			continue
		var old := "" if free_clock else hidden_art(m[1], d.attack_fx)
		if not free_clock and d.boss_feel and d.boss_feel.big_beat and m[1] == d.boss_feel.big_beat.attack:
			old += " BossPilsalSky"  # 필살의 하늘·답 그림
		if old != "":
			print("BOSSFX_OLD_PICTURE %s %s: 시계를 묶으면 옛 그림이 나온다. HH_BOARD_FREE=1로 다시" % [m[0], old])
			refused += 1
			continue
		for i in 60:
			player.global_position = at
			await process_frame
		var cdir := out.path_join("clip%d" % mi)
		var cn := [0]
		if clip:
			DirAccess.make_dir_recursive_absolute(cdir)
		if not AttackSwap.to(e.attack, m[1]):  # 같은 종류 연속 금지·큰 박자 잠금에 막히면 앞 기술을 또 찍었다 (12-21): 판은 이름대로 강제
			if e.attack.has_meta(BossBigBeat.LOCK):
				e.attack.remove_meta(BossBigBeat.LOCK)
			e.attack.data = m[1]
		var vol: FxVolumeMeter = FxVolumeMeter.new() if OS.get_environment("HH_FXVOL") == "1" else null  # 효과 볼륨 (docs/fx_volume.md)
		var vbase: Image = null
		var vn := [0]
		var tell: FxVolumeMeter = FxVolumeMeter.new() if vol else null  # 예고(빌드업)는 따로: 영웅 기술엔 예고가 없어 비교는 친 뒤만
		if vol:  # 바탕 = 예고 직전 화면 (대장만, 효과 없음)
			FxVolumeMeter.clear_leftovers(e)  # 앞 기술 띠·장판 지움 (지운 뒤 한 칸 그리고 바탕)
			FxVolumeMeter.hide_others(self, e)
			FxVolumeMeter.hide_body(e)
			FxVolumeMeter.recenter(at + ((e.global_position - at) * 0.5).limit_length(150.0))  # 이 기술 동안 영웅 쪽 가운데 (대장 쪽으로 최대 150 — 거인은 멀어서 가운데가 화면 밖이었음)
			FxVolumeMeter.show_tell(e, true)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vbase = root.get_texture().get_image()
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		if OS.get_environment("HH_BOARD_FAR") == "1":  # 사이가 보여야 하는 기술 (줄·탄): 예고가 정말 시작될 때까지 (안내 띠·이름 띠 동안은 안 시작돼 그새 걸어왔다) 거리를 붙든다
			e.global_position = at - spot
			for i in 600:
				if e.attack.begin_windup(e.global_position, player):
					break
				e.attack.hold(1.0)
				await process_frame
				player.global_position = at
				e.global_position = at - spot
				e.attack.data = m[1]
		else:
			for again in 900:  # 아군 장면의 고요(29) 동안은 예고가 안 선다: 설 때까지 다시
				if e.attack.begin_windup(e.global_position, player):
					break
				player.global_position = at
				await process_frame
				e.attack.hold_left = 0.0
				e.attack.data = m[1]
				e.attack.state = EnemyAttack.State.READY
		EnemyActions.on_windup(e)
		if vol:  # 겨냥이 정해진 뒤 화면을 공격 자리 가운데로 다시 세우고, 예고를 숨긴 채 바탕을 다시 찍음 (한 칸)
			FxVolumeMeter.show_tell(e, false)
			FxVolumeMeter.hide_body(e)
			FxVolumeMeter.recenter(FxVolumeMeter.area_center(e.attack))
			player.global_position = at
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vbase = root.get_texture().get_image()
			FxVolumeMeter.show_tell(e, true)
		var cap := int((m[1] as EnemyAttackData).windup * 60.0) + 240
		while e.attack.state == EnemyAttack.State.WINDUP and cap > 0:
			cap -= 1
			player.global_position = at
			await (RenderingServer.frame_post_draw if clip or vol else process_frame)
			_clip(clip, cdir, cn)
			_vol(tell, vbase, vn)
		if OS.get_environment("HH_BOARD_ROOT") == "1" and (m[1] as EnemyAttackData).root_time > 0.0:  # 무적이라 안 걸리는 묶기를 건다 (걸린 뒤의 그림)
			player.cc_guard.root(e, (m[1] as EnemyAttackData).root_time, 0.5)
		if clip:  # 친 순간 = 예고 고리의 마지막 칸(상태가 바뀐 뒤 찍힘): 전후 판이 칸 이름(ms)을 맞추게 (12-21)
			var fh := FileAccess.open(cdir.path_join("hit.txt"), FileAccess.WRITE)
			fh.store_string(str(int(cn[0]) - 1))
			fh.close()
		if vol:
			FxVolumeMeter.show_tell(e, false)  # 친 뒤: 대장 자기 예고(다음 기술·이어치기 띠)도 빼고 그림만
		var rows: Array = []
		var shot := 0
		for f in COST_FRAMES + int(OS.get_environment("HH_BOARD_TAIL")):  # HH_BOARD_TAIL = 뒤 칸 더 (연타 끝까지)
			player.global_position = at
			await RenderingServer.frame_post_draw
			rows.append(_calls())
			_clip(clip, cdir, cn)
			if vol:
				FxVolumeMeter.show_tell(e, false)  # 칸마다: 친 뒤 새로 뜬 이어치기·다음 기술 예고도 (다음 칸부터)
			_vol(vol, vbase, vn)
			if OS.get_environment("HH_BOARD_NO_SHOTS") != "1" and shot < times.size() and f >= int(round(float(times[shot]) * 60.0)):
				root.get_texture().get_image().save_png("%s/m%d_%d.png" % [out, mi, shot])
				shot += 1
		_print(m[0], rows)
		if vol:
			var ad := m[1] as EnemyAttackData
			print("FXINFO %s mode %d n %d kind %s damage %.1f basic %d call %d pilsal %d free %d" % [m[0].replace(" ", "_"), mode, mi,
				EnemyAttackData.Kind.keys()[ad.kind], ad.damage, int(CommanderBasic.is_basic(ad)), int(BossCallFx.is_call(ad)),
				int(EnemyAttackFx.is_pilsal(e, ad)), int(free_clock)])
			_print_vol(m[0], vol, d, mode)
			print("FXVOL tell %s mode %d %s" % [m[0].replace(" ", "_"), mode, FxVolumeMeter.line(tell.summary())])
			vol.save_peak("%s/peak%d.png" % [out, mi])
		e.attack.hold(9999.0)
		for i in 90:
			player.global_position = at
			await process_frame
		e.global_position = at - spot  # 갈고리·돌진으로 밀린 자리 되돌림
	ShotFixed.unpin()
	quit(3 if refused == moves.size() else 0)


## 시계를 묶으면 안 그려지는 이 기술의 그림 이름 (없으면 빈 글, 시험 test_shot_board_guard).
static func hidden_art(a: EnemyAttackData, fx: EnemyFxSet, deep: int = 0) -> String:
	var out := PackedStringArray()
	if a.follow_up and deep < 8:  # 이어치기까지 찍힌다
		var next := hidden_art(a.follow_up, fx, deep + 1)
		if next != "":
			out.append(next)
	if a.debuff:
		out.append("BossDebuff")
	if a.marks:
		if a.marks.fold_paper:
			out.append("FoldPaper")
		if a.marks.fall:
			out.append("AcornFall")
		if a.marks.roll:
			out.append("LogRollFx")
		if a.marks.jaws:
			out.append("TrapSnapFx")
	if fx and fx.element_set() and fx.element_set().spike_leaps.has(BossElementFx.move_id(a)):
		out.append("IceSpikes")
	if a.leap and fx and fx.element and fx.element.stream:
		out.append("BeeStream")
	return "+".join(out)


## 효과 볼륨 한 칸 (2칸마다 = 33ms).
func _vol(m: FxVolumeMeter, base: Image, n: Array) -> void:
	if _vol_keep:
		FxVolumeMeter.hide_others(self, _vol_keep)
		FxVolumeMeter.hide_body(_vol_keep)  # 칸마다: 뛰기(EnemyLeap)가 내려앉으며 몸을 다시 켰다 — 다음 기술 바탕에 거인 몸이 들어가 '사라진 몸'이 효과로 (오이당 12-22)
		FxVolumeMeter.hold_view()  # 새로 나온 졸병은 다음 칸부터 숨음 (재는 건 2칸마다)
	if m and int(n[0]) % 2 == 0:
		m.add(root.get_texture().get_image(), base)
	if m:
		n[0] = int(n[0]) + 1


## FXVOL enemy <기술> t<비교 단계> <값> | 영웅 그 단계 대비 % (정예 1·중장 2·대장 3, 어려움·지옥 +1; HH_FXVOL_TIER로 덮어씀).
func _print_vol(tag: String, m: FxVolumeMeter, d: EnemyData, mode: int) -> void:
	var t := FxVolumeTable.tier_for(d, mode)
	if OS.get_environment("HH_FXVOL_TIER") != "":
		t = int(OS.get_environment("HH_FXVOL_TIER"))
	var s := m.summary()
	var tb := FxVolumeTable.get_default()
	var cmp := tb.percent_line(s, t) if tb and tb.volume[t] > 0.0 else "vs hero t%d: (no table)" % t
	print("FXVOL enemy %s mode %d t%d %s | %s" % [tag.replace(" ", "_"), mode, t, FxVolumeMeter.line(s), cmp])


## 영상 한 장 (2칸마다).
func _clip(on: bool, dir: String, n: Array) -> void:
	if on:
		if int(n[0]) % 2 == 0:
			var k := int(n[0]) / 2
			if OS.get_environment("HH_BOARD_MP4") == "1":  # 러너 encode_frames가 clip<n>.mp4로 (f_<번호>+times.txt, 12-22 PC 가볍게)
				root.get_texture().get_image().save_png("%s/f_%04d.png" % [dir, k])
				var tf := FileAccess.open(dir.path_join("times.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(dir.path_join("times.txt")) else FileAccess.WRITE)
				tf.seek_end()
				tf.store_line("%d" % (k * 33))
				tf.close()
			else:
				root.get_texture().get_image().save_png("%s/f%04d.png" % [dir, k])
		n[0] = int(n[0]) + 1


## 이름난 기술 (같은 이름은 한 번) + 큰 박자 — 앞에서 MAX_MOVES개.
func _moves(e: Enemy, d: EnemyData) -> Array:
	var out: Array = []
	var seen := {}
	for p: EnemyAttackData in e.attack.patterns:
		if p == null:
			continue
		var n := _label(p)  # 이름 없는 평타·버릇은 sub_resource id로 (정예는 이름 없는 것뿐인 것도 있음)
		if n == "" or seen.has(n):
			continue
		seen[n] = true
		out.append([n, p])
	if OS.get_environment("HH_BOARD_READS") == "1":  # 버릇 읽기 기술(갈다합 갈고리 창 등, 패턴 밖)도 (12-21) + 그 이어치기
		for t in d.traits:
			for p: EnemyAttackData in [t.get("habit_near_attack"), t.get("habit_far_attack")]:
				for q: EnemyAttackData in [p, p.follow_up if p else null]:
					var qn := _label(q)
					if qn != "" and not seen.has(qn):
						seen[qn] = true
						out.append([qn, q])
	if d.boss_feel and d.boss_feel.big_beat and d.boss_feel.big_beat.attack:
		out.append([d.boss_feel.big_beat.label if d.boss_feel.big_beat.label != "" else "큰 박자", d.boss_feel.big_beat.attack])
	if OS.get_environment("HH_BOARD_DRAWS") == "1" and d.boss_feel and d.boss_feel.draw_pool:  # 뽑기 기술도 (보통 판에서 모습만)
		for p: EnemyAttackData in d.boss_feel.draw_pool.skills:
			if _label(p) != "" and not seen.has(_label(p)):
				seen[_label(p)] = true
				out.append([_label(p), p])
	if out.is_empty() and e.attack.data:
		out.append([_label(e.attack.data) if _label(e.attack.data) != "" else "attack", e.attack.data])
	print("FXMOVES total %d max %d" % [out.size(), MAX_MOVES])
	var only := OS.get_environment("HH_BOARD_ONLY")
	if only != "":  # 고른 기술은 MAX_MOVES 밖이어도 찍음 (이름·resource_name·sub_resource id 어느 것으로든, 12-21)
		for m in out:
			if m[1] != null and (m[0] == only or _ids(m[1]).has(only)):
				return [[only, m[1]]]
	return out.slice(0, MAX_MOVES)


## 판에 쓸 이름: move_name → resource_name → sub_resource id (이름 없는 버릇·이어치기, 게임 데이터는 그대로).
func _label(p: EnemyAttackData) -> String:
	if p == null:
		return ""
	var ids := _ids(p)
	return ids[0] if ids.size() > 0 else ""


func _ids(p: EnemyAttackData) -> PackedStringArray:
	var out := PackedStringArray()
	for v in [p.move_name, String(p.resource_name), p.get_scene_unique_id()]:
		if v != "":
			out.append(v)
	return out


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _print(tag: String, rows: Array) -> void:
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	var n := maxf(rows.size(), 1.0)
	print("BOSSFX %s draws_avg %.1f draws_max %d prims_avg %.0f frames %d" % [tag, s / n, int(m), p / n, rows.size()])
