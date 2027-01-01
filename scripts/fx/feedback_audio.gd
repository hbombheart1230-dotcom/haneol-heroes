class_name FeedbackAudio
extends RefCounted
## Feedback의 소리 (효과음 목소리 풀·소리 묶음·명중 소리 겹)와 음악 (장면 밖 재생기 하나, 같은 곡 이어 듣기, 겹쳐 바꾸기).
## 상태(_sounds·_players·_voices·_playing·_last_played·_rng, 정적 _music·_music_tween)는 Feedback에 그대로 — 시험·MusicDirector가 읽는다.
## feedback.gd에서 나눔 (400줄, 동작 같음).


## 소리 부탁을 엿보는 곳 (tools/audit/sound_trace.gd·시험만 채운다, 게임에선 늘 비어 있음): (종류, 최소 간격, 음높이, 더한 dB, 중요).
## 거르기(간격·한 틀 상한·목소리 수) 전에 불러, 묻히거나 잘린 부탁도 보인다. 큰 순간은 종류 앞에 "moment:"가 붙는다.
static var probe: Callable


## Feedback._ready: 합성 소리, 목소리 수만큼 재생기 (일시정지 중에도), 음악 재생기 (트리 루트에 하나).
static func setup(f: Feedback) -> void:
	for kind in SfxSynth.DURATIONS.keys():
		if f.bank == null or not f.bank.has(kind):  # 소리 묶음에 있으면 play가 늘 그것을 낸다: 판마다 안 들릴 소리를 점마다 셈하지 않는다
			f._sounds[kind] = SfxSynth.make(kind)
	f._voices = SfxVoices.new(f.sfx_voices)
	f._playing.resize(f.sfx_voices)
	for i in f.sfx_voices:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"  # 설정 "효과음 크기"
		p.volume_db = f.sfx_volume_db
		p.process_mode = Node.PROCESS_MODE_ALWAYS  # 인트로·영웅 고르기(일시정지 중)에도 단추 소리
		f.add_child(p)
		f._players.append(p)
	if Feedback._music == null or not is_instance_valid(Feedback._music):  # 앱 시작 장면(boot.gd)이 입장 곡을 틀어 둔 재생기면 넘겨받는다 (곡이 끊기지 않게)
		Feedback._music = f.get_tree().root.get_node_or_null(^"HanulMusic") as AudioStreamPlayer
	if Feedback._music == null or not is_instance_valid(Feedback._music):
		Feedback._music = AudioStreamPlayer.new()
		Feedback._music.name = "HanulMusic"
		Feedback._music.bus = &"Music"  # 설정 "음악 크기"
		Feedback._music.process_mode = Node.PROCESS_MODE_ALWAYS
		f.get_tree().root.add_child.call_deferred(Feedback._music)
	Feedback._music.volume_db = f.music_volume_db


const KEY_PRIO := 4

## pitch = 음높이 배율 (연타 1 → 2 → 3타로 올라가는 퍽 소리 등).
## key = 중요한 순간의 소리: 떼 버스를 거치지 않고(낮아지지 않음) 떼에 밀려 잘리지 않는다.
static func play(f: Feedback, kind: StringName, min_gap: float, pitch: float, min_pitch: float, db_add: float = 0.0, key: bool = false) -> AudioStreamPlayer:
	if probe.is_valid():
		probe.call(kind, min_gap, pitch, db_add, key)
	var bank := f.bank
	var crowd := bank != null and not key and bank.crowd.has(kind)
	if crowd and min_gap > 0.0:
		min_gap = maxf(min_gap, f._rng.randf_range(bank.crowd_gap.x, bank.crowd_gap.y))
	if bank != null and not key:
		min_gap = maxf(min_gap, float(bank.hard_gap.get(kind, 0.0)))
	if not f.sfx_enabled or not (f._sounds.has(kind) or (bank and bank.has(kind))):
		return null
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(f._last_played.get(kind, -INF)) < min_gap:
		return null
	var prio := bank.prio(kind) if bank else 1
	if key:
		prio = maxi(prio, KEY_PRIO)
	if bank and not f._voices.admit(kind, prio, Engine.get_process_frames(), bank.frame_max_same,
			bank.frame_max_total, bank.frame_keep_prio):
		return null  # 이 프레임에 이미 많이 시작함: 건너뜀
	for k in f._players.size():  # 미리 만든 배열을 채워 쓴다 (소리마다 새 배열을 만들지 않게)
		f._playing[k] = f._players[k].playing
	var i := f._voices.pick(kind, prio, bank.max_of(kind) if bank else 0, now, f._playing)
	if i < 0:
		return null  # 더 중요한 소리로 꽉 참
	if bank:
		f._voices.note(kind, prio, bank.frame_keep_prio)
	f._last_played[kind] = now
	var p := f._players[i]
	if bank and bank.has(kind):
		p.stream = bank.pick(kind, f._rng)
		p.volume_db = f.sfx_volume_db + bank.db(kind) + bank.picked_trim(kind)
		p.pitch_scale = bank.pitch_of(kind, f._rng)
		var vary: Vector2 = bank.vary.get(kind, Vector2.ZERO)
		if vary != Vector2.ZERO:
			p.pitch_scale *= VfxRng.range_f(1.0 - vary.x, 1.0 + vary.x)
			p.volume_db += VfxRng.range_f(-vary.y, vary.y)
		if crowd:
			_spread(p, bank, f._voices.stacked(kind, now, bank.stack_time))
	else:
		p.stream = f._sounds[kind]
		p.volume_db = f.sfx_volume_db
		p.pitch_scale = 1.0
	p.volume_db += db_add
	p.bus = SfxFocus.BUS if crowd and SfxFocus.has_bus() else &"SFX"
	p.pitch_scale = maxf(p.pitch_scale * pitch, min_pitch)  # min_pitch: 무작위 폭으로 이 밑으로 내려가지 않게 (낮은 음 끊김)
	FrameLogTally.snd()
	p.play()
	if bank:
		for l: Array in bank.layers_of(kind):  # 소리 묶음 '새로': 겹 (북 처치 밑 서브 쿵 등) — 겹의 겹은 없음
			if StringName(l[0]) != kind:
				play(f, StringName(l[0]), 0.0, pitch * float(l[1]), 0.0)
	return p


## 울리는 중인 이 종류의 소리를 끊는다 (늦은 회피 봐주기: 맞은 소리).
static func hush(f: Feedback, kinds: Array[StringName]) -> void:
	for i in f._players.size():
		if f._players[i].playing and f._voices.kinds[i] != &"" and kinds.has(f._voices.kinds[i]):
			f._players[i].stop()


## 같은 떼 소리가 잇따를 때 n번째(0 = 처음): 높낮이를 아래·위로 번갈아 벌리고 조금씩 작게 (셋까지) — 같은 파일이 겹쳐 하나로 커지지 않게.
static func _spread(p: AudioStreamPlayer, bank: SoundBank, n: int) -> void:
	p.pitch_scale *= stack_pitch(n, bank.stack_pitch)
	p.volume_db -= mini(n, 3) * bank.stack_db


static func stack_pitch(n: int, step: float) -> float:
	n = 0 if n <= 0 else (n - 1) % 3 + 1  # 셋을 넘으면 1·2·3으로 돈다 (끝이 없으면 음이 두 배가 되거나 0 아래로 떨어진다)
	return 1.0 + step * ((n + 1) / 2) * (1.0 if n % 2 == 0 else -1.0)


## 장면이 곧 바뀌는 단추 소리: 트리 루트의 한 번짜리 재생기로 내어 판을 다시 읽어도 끊기지 않게 (끝나면 스스로 사라짐).
static func play_over_scene(f: Feedback, kind: StringName) -> void:
	if not f.sfx_enabled or not f.is_inside_tree() or f.bank == null or not f.bank.has(kind):
		return
	if probe.is_valid():
		probe.call(kind, 0.0, 1.0, 0.0, true)
	var p := AudioStreamPlayer.new()
	p.stream = f.bank.pick(kind, f._rng)
	p.volume_db = f.sfx_volume_db + f.bank.db(kind) + f.bank.picked_trim(kind)
	p.bus = &"SFX"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.autoplay = true
	p.finished.connect(p.queue_free)
	f.get_tree().root.add_child.call_deferred(p)


## 명중 소리 겹 (S1·S2): 공통 몸통 + 영웅 재질 (HeroData.hit_sfx) + 큰 타격 확인음·국악 양념.
static var _hit_frame := -1
static var _big_frame := -1


## 한 프레임에 여러 적을 맞혀도 명중 소리는 한 번 (12-18 4타 끊김: 한 타마다 목소리 고르기 ~0.14ms, 무리 일제 명중에 몰림).
## 들리는 것은 같다: 같은 소리는 어차피 0.04초 안에 다시 안 난다(min_gap). 반환: 1 = 몸통·재질, 2 = 큰 타격 확인음 (비트).
static func hit_parts(frame: int, big: bool) -> int:
	var parts := 0
	if frame != _hit_frame:
		_hit_frame = frame
		parts |= 1
	if big and frame != _big_frame:
		_big_frame = frame
		parts |= 2
	return parts


static func play_hit(f: Feedback, amount: int) -> void:
	var parts := hit_parts(Engine.get_process_frames(), amount >= f.feel.big_hit_damage)
	if parts & 1:
		f.play(&"hit")
		for kind in f.hit_layers():
			f.play(kind)
	if parts & 2:
		if f.feel.big_hit_sfx != &"":
			f.play(f.feel.big_hit_sfx, f.feel.big_hit_sfx_gap)
		var g := f.feel.impact_data().big_hit_gugak  # 국악 덧소리는 결정타에 몰아준다 (ImpactFeelData, 기본 없음)
		if g != &"":
			f.play(g, 0.12)


## 무대 음악 (같은 곡이면 이어서). null이면 멈춘다.
## fade > 0이면 지금 곡을 줄이면서 새 곡을 겹쳐 키운다 (보스 등장·판 끝). 사이에 소리가 비지 않는다 (MusicCrossfade).
static func play_music(f: Feedback, stream: AudioStream, fade: float) -> void:
	var music := Feedback._music
	if music == null:
		return
	# 새 요청은 진행 중인 전환을 먼저 끊는다 (보스 전환 도중 재시작 → 무대 음악이 이겨야 한다).
	var was_switching := Feedback._music_tween != null and Feedback._music_tween.is_valid()
	if was_switching:
		Feedback._music_tween.kill()
		Feedback._music_tween = null
	if stream == music.stream and music.playing:
		music.volume_db = f.music_volume_db  # 줄어들던 소리 되돌리기
		return
	if fade > 0.0 and music.playing and music.is_inside_tree():
		if MusicCrossfade.can_copy(music.stream):
			Feedback._music_tween = MusicCrossfade.start(music, stream, fade, f.music_volume_db)
		else:  # 무대 노래(인터랙티브): 지금 구간을 줄이고 바꿔 키운다
			Feedback._music_tween = music.create_tween()
			Feedback._music_tween.tween_property(music, "volume_db", -40.0, fade)
			Feedback._music_tween.tween_callback(f._start_music.bind(stream))  # 인스턴스에 묶는다: 다시 읽기로 이 Feedback이 풀리면 조용히 안 불림 (예전 그대로, Codex)
			Feedback._music_tween.tween_property(music, "volume_db", f.music_volume_db, fade)
		return
	start_music(f, stream)


static func start_music(f: Feedback, stream: AudioStream) -> void:
	var music := Feedback._music
	music.stream = stream
	music.volume_db = f.music_volume_db
	if stream == null:
		music.stop()
	elif music.is_inside_tree():
		music.play()
	else:
		music.play.call_deferred()  # 방금 만들어 아직 트리에 붙기 전


## 음악을 db만큼 낮췄다가 (t_in초) hold초 머문 뒤 t_out초에 되돌린다. 곡 전환(_music_tween) 중이면 그대로 둔다 (전환이 이겨야 한다).
static func duck_music(f: Feedback, db: float, t_in: float, hold: float, t_out: float) -> void:
	var music := Feedback._music
	if music == null or db <= 0.0 or not music.playing or not music.is_inside_tree():
		return
	if Feedback._music_tween != null and Feedback._music_tween.is_valid():
		return
	var tw := music.create_tween()
	tw.set_ignore_time_scale(true)  # 타격 멈춤·느린 시간에 늘어나지 않게 (실제 시간)
	tw.tween_property(music, "volume_db", f.music_volume_db - db, maxf(t_in, 0.01))
	tw.tween_interval(maxf(hold, 0.0))
	tw.tween_property(music, "volume_db", f.music_volume_db, maxf(t_out, 0.01))
	Feedback._music_tween = tw  # 곡 전환이 오면 이것을 끊고 (play_music) 소리를 되돌린다
