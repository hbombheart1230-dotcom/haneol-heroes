extends "res://tools/sim/game_autopilot.gd"
## 손맛 점검 (12-16, 측정만): 진짜 판 한 번을 봇이 돌리는 동안 소리·진동·흔들림·멈춤을 물리 틱마다 읽어 [ft] 줄로 남긴다.
## 게임 코드는 건드리지 않는다 — 재생기(AudioStreamPlayer)·Haptics.last·Feedback.trauma·GameTime.trace를 엿본다.
## env: HH_AP_STAGE, HH_AP_SEEDS (기본 11), HH_AP_MISS (기본 0.2), HH_AP_SPEED (기본 4), HH_AP_LIMIT.

var _watch: Array = []  # [player, last_stream, last_pos, was_playing]
var _rev: Dictionary = {}  # stream → kind
var _trauma := 0.0
var _kick := 0.0
var _gt_seen := 0
var _hooked: Object = null
var _scr_re := RegEx.create_from_string("(Screen|Banner|Clear|Card|Cue|Intro|Result|Finale|Stamp|LevelUp|Name|Cry|Sky|Flash|SetPiece|Ally|Wave)")


func plan() -> Dictionary:
	var d := _env_plan()
	if not d.has("seeds"):
		d["seeds"] = [11]
	if not d.has("miss"):
		d["miss"] = [0.2]
	return d


func _initialize() -> void:
	GameTime.tracing = true
	physics_frame.connect(_poll)
	super()


func _t() -> String:
	return "%.3f" % (Engine.get_physics_frames() / float(60 * K))


func _log(s: String) -> void:
	print("[ft] %s %s" % [_t(), s])


func _on_node_added(n: Node) -> void:
	super(n)
	if n is AudioStreamPlayer or n is AudioStreamPlayer2D or n is AudioStreamPlayer3D:
		_watch.append([n, null, 0.0, false])
	if n is Enemy:
		(n as Enemy).killed.connect(_on_killed)
		_log("spawn %s" % _enemy_tag(n as Enemy))
	var sc: Script = n.get_script()
	if sc and sc.get_global_name() != &"" and _scr_re.search(String(sc.get_global_name())) != null:
		_log("node %s" % sc.get_global_name())


func _enemy_tag(e: Enemy) -> String:
	if e.data == null:
		return "?"
	return "%s%s%s" % [e.data.resource_path.get_file().get_basename(), " BOSS" if e.data.is_boss else "", " ELITE" if e.data.is_elite else ""]


func _on_killed(e: Enemy) -> void:
	_log("kill %s" % _enemy_tag(e))


func _kind_of(s: AudioStream) -> String:
	if s == null:
		return "null"
	if _rev.has(s):
		return _rev[s]
	var fb := Feedback.instance
	if fb:
		for k in fb._sounds:
			if fb._sounds[k] == s:
				_rev[s] = "synth:" + String(k)
				return _rev[s]
		if fb.bank:
			for k in fb.bank.sounds:
				var v = fb.bank.sounds[k]
				var arr: Array = v if v is Array else [v]
				for x in arr:
					if x == s:
						_rev[s] = String(k)
						return _rev[s]
	return s.resource_path.get_file() if s.resource_path != "" else s.get_class()


func _hook() -> void:
	var fb := Feedback.instance
	if fb == null or fb == _hooked:
		return
	_hooked = fb
	_trauma = fb.trauma
	if fb.player:
		fb.player.dash_started.connect(func(_d: Vector2) -> void: _log("ev dash"))
		fb.player.evaded.connect(func() -> void: _log("ev evade"))
		fb.player.hurt.connect(func(a: int) -> void: _log("ev hurt %d" % a))
	if fb.skill_caster:
		fb.skill_caster.skill_cast.connect(func(slot: int, hits: int) -> void:
			var d := fb.skill_caster.def_of(slot)
			_log("ev cast slot=%d hits=%d def=%s" % [slot, hits, d.resource_path.get_file() if d else "-"]))
		fb.skill_caster.combo_count.connect(func(n: int) -> void: _log("ev combo %d" % n))


func _poll() -> void:
	if not GameTime.tracing:  # 시뮬 reset_all이 끈다
		GameTime.tracing = true
		_gt_seen = 0
		_log("gametime merge_gap_ms=%d keep=%.2f" % [GameTime.merge_gap_ms, GameTime.merge_keep_s])
	_hook()
	for w in _watch:
		var p = w[0]
		if not is_instance_valid(p):
			continue
		var playing: bool = p.playing
		if playing:
			var pos: float = p.get_playback_position()
			if not w[3] or p.stream != w[1] or pos + 0.02 < float(w[2]):
				var par: Node = p.get_parent()
				var who: String = String(par.get_script().get_global_name()) if par and par.get_script() else (String(par.name) if par else "-")
				_log("snd %s db=%.1f bus=%s pitch=%.2f len=%.2f from=%s" % [_kind_of(p.stream), p.volume_db, p.bus, p.pitch_scale,
					p.stream.get_length() if p.stream else 0.0, who])
			w[2] = pos
		w[1] = p.stream
		w[3] = playing
	if not Haptics.last.is_empty():
		_log("hap %dms amp=%.2f" % [int(Haptics.last[0]), float(Haptics.last[1])])
		Haptics.last = []
	var fb := Feedback.instance
	if fb:
		if fb.trauma > _trauma + 0.002:
			_log("shake +%.3f -> %.3f" % [fb.trauma - _trauma, fb.trauma])
		_trauma = fb.trauma
		var kl := fb._kick.length()
		if kl > _kick + 0.5:
			_log("kick %.1fpx" % kl)
		_kick = kl
	if GameTime.trace.size() > 0:
		for i in range(mini(_gt_seen, GameTime.trace.size()), GameTime.trace.size()):
			var tr: Array = GameTime.trace[i]
			_log("stop %.3fs x%.2f %s%s" % [float(tr[1]), float(tr[2]), tr[3], " MERGED" if tr[4] else ""])
		_gt_seen = GameTime.trace.size()
		if _gt_seen >= GameTime.TRACE_MAX - 8:
			GameTime.trace.clear()
			_gt_seen = 0
