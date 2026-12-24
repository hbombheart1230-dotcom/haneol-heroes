class_name Feedback
extends Node
## 타격감 허브: 화면 흔들림, 데미지 숫자, 효과음.
## 게임 로직은 static 함수만 호출한다 (씬에 Feedback 노드가 없으면 아무 일도 안 함 → 테스트 안전).

static var instance: Feedback
## 피해가 들어간 적 명중 수 (늘기만 한다, 칼·내닫기 타격·기술 모두): 연타 숫자(ComboCounter)가 늘어난 만큼 센다.
static var hit_serial: int = 0
const FEEL_PATH := "res://data/feel/combat_feel.tres"

@export var camera: Camera2D
@export var fx: FxLayer
@export var player: Player
@export var skill_caster: SkillCaster
## 화면 흔들림 최대 이동(px)과 감쇠(초당 trauma).
@export var max_shake: float = 18.0
@export var shake_decay: float = 2.5
@export var sfx_enabled: bool = true
@export var sfx_volume_db: float = -8.0
## 녹음된 효과음 (CC0). 없는 종류는 SfxSynth 합성음.
@export var bank: SoundBank
## 동시에 울릴 수 있는 효과음 수 (명중 몸통 + 영웅 재질 겹 + 확인음).
## 12 → 16 (소리 점검 12-24): 무리 싸움에서 12칸이 늘 차 한 판에 수백 소리가 빠지거나 중간에 잘렸다.
@export var sfx_voices: int = 16
## 배경 음악 음량(dB).
@export var music_volume_db: float = -14.0
## 타격감 공통 수치 (멈춤·처치 날림·먹물·방향 흔들림).
@export var feel: CombatFeelData = preload("res://data/feel/combat_feel.tres")
## 회피 성공(튕김)·반격(한칼) 연출 수치 (비면 ParryFeelData 기본 파일).
var parry: ParryFeelData

## 0~1. 흔들림 크기 = trauma^shake_exponent × max_shake.
var trauma: float = 0.0
var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _voices: SfxVoices
var _playing: Array[bool] = []
## 같은 소리가 한 프레임에 겹쳐 터지지 않게 (소리별 마지막 재생 시각).
var _last_played: Dictionary = {}
var _rng := RandomNumberGenerator.new()
## 화면 흔들림 전용 난수: _rng는 소리 고르기도 뽑는데 소리는 실제 시각 간격으로 걸러져, 같이 쓰면 기계 속도에 따라 흔들림이 갈렸다 (12-21).
var _shake_rng := RandomNumberGenerator.new()
## 처치·먹물 이펙트 (fx 아래에 만든다).
var kill_fx: KillFx
## 기술 이펙트 입자 (fx 아래에 만든다).
var skill_vfx: SkillVfx
## 그려진 기술 이펙트 (물결·번개·유성·꽃잎 그림).
var decals: VfxDecals
## 방향 흔들림: 마지막으로 민 방향과, 돌아오는 밀림 오프셋(px).
var _shake_dir: Vector2 = Vector2.ZERO
var _kick: Vector2 = Vector2.ZERO
var _last_kill_freeze: float = -INF
var _last_haptic: float = -INF
var _last_haptic_power: float = 0.0  # 마지막 진동 세기 (ms × 세기, Haptics.passes_gap)
## 음악 재생기는 장면 밖(트리 루트)에 하나만 두어, 다시 시작(장면 다시 불러오기)해도 곡이 이어진다.
static var _music: AudioStreamPlayer
static var _music_tween: Tween


func _ready() -> void:
	GameTime.merge_gap_ms = int(feel.stop_merge_gap * 1000.0) if feel else 0  # 멈춤 한 박자로 묶기 (0 = 끔)
	GameTime.merge_keep_s = feel.stop_merge_keep if feel else 0.2
	GameTime.keep_merged = BigMomentData.get_default().flag(&"keep_merged_stops")  # 큰 순간 시험판: 멈춤 안 버림
	instance = self
	if feel == null:
		feel = CombatFeelData.new()
	if parry == null:
		parry = ParryFeelData.get_default()
	if fx:
		kill_fx = KillFx.new(feel)
		fx.add_child(kill_fx)
		decals = VfxDecals.new(feel)
		fx.add_child(decals)
		skill_vfx = SkillVfx.new(feel)
		fx.add_child(skill_vfx)
		SkillArtLayer.setup(self)
	FeedbackAudio.setup(self)  # 효과음 재생기·합성 소리·음악 재생기
	if player:
		player.dash_started.connect(func(_d: Vector2) -> void: play(&"dash"))
		player.evaded.connect(func() -> void:
			play(&"evade")
			ParryFx.on_evade(self, parry))
	if skill_caster:
		skill_caster.skill_started.connect(_on_skill_started)
		skill_caster.skill_cast.connect(_on_skill_cast)


## 연출이 화면을 한쪽으로 기울이는 만큼 (world px). 쓴 쪽이 0으로 되돌린다 (PilsalTrapView).
var look := Vector2.ZERO


func _exit_tree() -> void:
	if instance == self:
		instance = null
		HitSpread.clear()
		SfxFocus.reset()
		GameTime.merge_gap_ms = 0  # 묶기는 이 연출과 함께 (시험·장면이 바뀌어도 남지 않게)
		GameTime.merge_keep_s = 0.2


func _process(delta: float) -> void:
	SfxFocus.tick(delta / maxf(Engine.time_scale, 0.001))
	HitSpread.flush(player)  # 이 틀에 맞은 적들의 먹 방울·입자 (여럿이면 가까운 넷만 지금)
	trauma = maxf(trauma - shake_decay * delta, 0.0)
	_kick = _kick * maxf(1.0 - feel.kick_return * delta, 0.0)
	if _kick.length_squared() < 0.01:
		_kick = Vector2.ZERO
	if camera:
		camera.offset = shake_offset() + _kick + look  # 판정 화면(CameraView)은 offset을 빼고 본다
		var hold := HeroKnockData.get_default().edge_follow_speed if player != null and player.knock.holds_camera() else 0.0
		if hold > 0.0:
			camera.position_smoothing_speed = hold  # 화면 끝 밀침: 화면이 멈춰 있어 끝에 부딪히는 것이 보이게 (끝나면 follow_return_rate로 돌아옴)
		else:
			camera.position_smoothing_speed = follow_speed(camera.position_smoothing_speed,
				player != null and (player.is_dashing() or player.knock.flying() or player.hinder.blast.pushing()), feel, delta)  # 날아가는 영웅도 놓치지 않게


## 카메라 따라가기 빠르기 (순수 계산): 대시 중엔 바로 dash_follow_speed, 끝나면 follow_return_rate로 평소 값까지.
static func follow_speed(now: float, dashing: bool, f: CombatFeelData, delta: float) -> float:
	if dashing:
		return maxf(now, f.dash_follow_speed)
	return move_toward(now, f.follow_speed, f.follow_return_rate * delta)


## 이번 프레임 흔들림 오프셋. 방향 흔들림이면 마지막 방향으로 주로 떨리고 옆으로는 조금만.
## 난수는 제 줄(_shake_rng): VfxRng·_rng는 실제 시각으로 거르는 그림·소리도 뽑아 기계 속도에 따라 흔들림·화면 중심이 갈렸다 (화면 중심을 읽는 적 판단까지, 12-21).
func shake_offset() -> Vector2:
	var s := pow(trauma, feel.shake_exponent) * max_shake
	if s <= 0.01:
		return Vector2.ZERO
	if feel.directional_shake and _shake_dir != Vector2.ZERO:
		return _shake_dir * _shake_rng.randf_range(-s, s) + _shake_dir.orthogonal() * _shake_rng.randf_range(-s, s) * feel.shake_side_ratio
	return Vector2(_shake_rng.randf_range(-s, s), _shake_rng.randf_range(-s, s))


## dir이 있으면 그 방향으로 흔들림이 치우친다.
func add_trauma(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)
	if dir.length_squared() > 0.0001:
		_shake_dir = dir.normalized()


## 화면을 dir 쪽으로 px만큼 밀었다가 돌아오게 한다.
func kick(dir: Vector2, px: float) -> void:
	if dir.length_squared() > 0.0001 and px > 0.0:
		_kick += dir.normalized() * px
		_shake_dir = dir.normalized()


## 효과음 (FeedbackAudio.play). pitch = 음높이 배율 (연타 1 → 2 → 3타로 올라가는 퍽 소리 등).
func play(kind: StringName, min_gap: float = 0.04, pitch: float = 1.0, min_pitch: float = 0.0) -> void:
	FeedbackAudio.play(self, kind, min_gap, pitch, min_pitch)


## 큰 순간 소리 (BigMoment): 소리 묶음 dB에 db_add를 더해 (평소 칼 소리 위로), 떼에 밀리지 않게.
func play_db(kind: StringName, db_add: float, pitch: float = 1.0) -> void:
	FeedbackAudio.play(self, kind, 0.0, pitch, 0.0, db_add, true)


## 무대 음악 (FeedbackAudio.play_music: 같은 곡이면 이어서, fade > 0이면 겹쳐 바꾸기). null이면 멈춘다.
## 음악을 잠깐 낮췄다 되돌린다 (우두머리 광폭 외침 등). 곡 전환 중이면 건드리지 않는다.
func duck_music(db: float, t_in: float, hold: float, t_out: float) -> void:
	FeedbackAudio.duck_music(self, db, t_in, hold, t_out)


func play_music(stream: AudioStream, fade: float = 0.0) -> void:
	FeedbackAudio.play_music(self, stream, fade)


## 겹쳐 바꾸기 중간의 곡 바꾸기 (트윈 콜백). 이 노드에 묶여 있어, 장면을 다시 읽어 노드가 풀리면 불리지 않는다.
func _start_music(stream: AudioStream) -> void:
	FeedbackAudio.start_music(self, stream)


## 지금 틀고 있는 곡 (없으면 null).
static func current_music() -> AudioStream:
	return _music.stream if _music != null and is_instance_valid(_music) else null


func music_playing() -> bool:
	return _music != null and is_instance_valid(_music) and (_music.playing or _music.stream != null)


## 시전 소리는 누른 틀에 (12-24 타격감 조사): 예전엔 skill_cast(기술이 끝날 때)에 붙어 뇌진격·유성·화폭·성좌진·파도격·벽력돌파가
## 누르고 0.1~0.8초 조용했다. 기술마다 정한 소리(세종·사임당 = 마법), 없으면 반격·칼.
func _on_skill_started(slot: SkillCaster.Slot, _d: SkillDef) -> void:
	var def := skill_caster.def_of(slot)
	if def and def.sfx != &"":
		play(def.sfx, 0.0)
	else:
		play(&"counter" if slot == SkillCaster.Slot.COUNTER else &"slash", 0.0)


## 기술이 끝난 때 (한 번에 치는 기술은 누른 틀과 같음): 시전 흔들림·결정타 국악·반격 연출. 소리는 맞는 소리만 남긴다.
func _on_skill_cast(slot: SkillCaster.Slot, hits: int) -> void:
	if slot == SkillCaster.Slot.COUNTER:
		ParryFx.on_counter(self, parry)
	var def := skill_caster.def_of(slot) if skill_caster else null
	ImpactFx.skill_accent(self, slot, hits, skill_caster.last_charge if skill_caster else 0.0)
	if slot == SkillCaster.Slot.COUNTER and hits > 0: HapticPlayer.cue(self, &"counter")  # 반격 성공
	if def and def.sfx != &"":  # 기술마다 정한 소리가 있는 영웅 (세종·사임당)
		if def.shake_once <= 0.0:
			add_trauma(skill_trauma_for(slot, hits))
		return
	var bite := skill_caster.finisher_bite if skill_caster and slot == SkillCaster.Slot.TAP else null
	if def == null or def.shake_once <= 0.0:
		add_trauma(bite.finisher_cast_trauma if bite else skill_trauma_for(slot, hits))  # 칼 박힘 마무리는 닿을 때 크게


## 기술 시전 흔들림 (CombatFeelData): 반격은 크게, 맞혔으면 보통, 헛치면 작게.
func skill_trauma_for(slot: SkillCaster.Slot, hits: int) -> float:
	if slot == SkillCaster.Slot.COUNTER:
		return feel.counter_trauma
	return feel.skill_trauma if hits > 0 else feel.skill_trauma_miss


# --- 게임 로직에서 부르는 static 진입점 ---

## dir: 맞은 방향 (공격자 → 적). 먹물이 그쪽으로 튄다. style: 피해 숫자 모양 (EnemyHits.number_style),
## bonus: 반격·뒤치기 글자 (HitBonus 깃발).
## who: 맞은 적 (있으면 먹 튐을 HitSpread가 나눔).
## number_at: 피해 숫자만 다른 자리에 (막는 적은 머리 위 방패 옆, GuardIcon.number_begin). 먹 튐·글자는 pos.
static func enemy_hit(pos: Vector2, amount: int, dir: Vector2 = Vector2.ZERO, style: int = -1, bonus: int = 0, number_at: Vector2 = Vector2.INF,
		who: Enemy = null) -> void:
	if amount > 0:
		hit_serial += 1
	if instance == null:
		return
	if instance.fx:
		instance.fx.add_number(pos if number_at == Vector2.INF else number_at, amount, style if style >= 0 else int(amount >= instance.feel.big_hit_damage))
		ImpactFx.hit_label(instance, pos, bonus)
	if instance.kill_fx:
		HitSpread.put(who, instance.kill_fx.drops.bind(pos, dir, instance.feel.drops_for(amount)))
	instance._play_hit(amount)


## 명중 소리 겹 (FeedbackAudio.play_hit).
func _play_hit(amount: int) -> void:
	FeedbackAudio.play_hit(self, amount)


## 지금 영웅의 명중 재질 소리 (없으면 빈 배열).
func hit_layers() -> Array[StringName]:
	return player.hero.hit_sfx if player and player.hero else ([] as Array[StringName])


## 정예 갑옷 깨짐 · 보스 휘청 (B3): 확인음 + 흔들림 + 진동.
static func poise_broken(_pos: Vector2, armor: bool) -> void:
	if instance == null:
		return
	instance.play(&"confirm_big", 0.0, 1.0 if armor else 0.85)  # 휘청은 낮게. 처치 확인음은 진짜 처치에만 (12-24: 대장 휘청 60번에 처치음이 났다)
	instance.add_trauma(instance.feel.poise_trauma)
	instance.haptic(instance.feel.haptic_impact_ms, instance.feel.haptic_impact_amp)


## 타격 진동 (Haptics → 설정 "타격 진동"을 따름). haptic_min_gap 안에 다시 오면 무시 (더 센 진동만 덮어씀). 진동했으면 true.
func haptic(ms: int, amplitude: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if not Haptics.passes_gap(now - _last_haptic, feel.haptic_min_gap, ms * amplitude, _last_haptic_power):
		return false
	if not Haptics.pulse(ms, amplitude):
		return false
	_last_haptic = now
	_last_haptic_power = ms * amplitude
	return true


## 기술이 내리꽂는 순간 짧은 진동.
static func impact_haptic() -> void:
	if instance:
		HapticPlayer.cue(instance, &"skill", instance.feel.haptic_impact_ms, instance.feel.haptic_impact_amp)


## 기술 이펙트 터뜨리기 (Feedback이 없으면 아무 일도 안 함 → 테스트 안전).
## level = 기술 강화 단계 (SkillDef.vfx_level).
## fit_radius > 0이면 그림 지름을 그 판정 반경에 맞춘다.
static func vfx_burst(data: SkillVfxData, pos: Vector2, dir: Vector2 = Vector2.ZERO, level: int = 0,
		fit_radius: float = 0.0, band_radius: float = 0.0) -> void:
	if instance == null or data == null:
		return
	if instance.decals:
		instance.decals.burst(data, pos, dir, level, fit_radius, band_radius)
	if instance.skill_vfx:
		instance.skill_vfx.burst(data, pos, dir, level)
	VfxStack.hero_burst(data, pos, dir, level, fit_radius)  # 뒤따르는 붓 그림 겹 (SkillVfxData.stack, 순신 효과 겹)
	StageLookFx.play(data, pos, dir, level, fit_radius)  # 모습 3·4단계 모양 (SkillVfxData.stage_look, pick: 순신·광개토·세종 가, 사임당 나)


## 경로를 따라 펼쳐지는 그림 띠 (직선 기술은 SkillVfxData, 회피 자취는 직접).
## width > 0이면 띠 폭을 그 값으로 (판정 폭에 맞춤, 강화 단계 크기 배율 대신).
static func vfx_strip_for(data: SkillVfxData, a: Vector2, b: Vector2, level: int = 0, width: float = -1.0) -> void:
	if instance and instance.decals:
		instance.decals.strip_for(data, a, b, level, width)
		VfxStack.hero_strip(data, a, b, width)


## 붓 획 하나 (세종 금빛 회피 자취 등).
static func vfx_stroke(a: Vector2, b: Vector2, width: float, time: float, color: Color) -> void:
	if instance and instance.fx:
		instance.fx.add_slash(a, b, width, time, color)


static func vfx_strip(tex: Texture2D, a: Vector2, b: Vector2, width: float, time: float, reveal: float, bright: float = 1.0,
		shadow: Color = Color(0, 0, 0, 0), shadow_size: float = 1.3, ease: bool = false) -> void:
	if instance and instance.decals:
		instance.decals.strip(tex, a, b, width, time, reveal, 1.0, bright)
		if shadow.a > 0.0:  # 띠 밑 먹 그림자 (가장자리 대비): 본획과 같은 진행률로 자람 (GPT-6.3 검토 12-19)
			instance.decals.ink_shadow.add_strip(tex, a, b, width * shadow_size, shadow, time, false, reveal, ease)


## 사임당 띠 (12-18 사임당식 순신): 꼬리 → 머리로 칠함 곡선(1-(1-k)^2)에 펼쳐지고 머리 부풂·꼬리부터 마름 (VfxDecals 띠 그대로).
static func vfx_strip_painted(tex: Texture2D, a: Vector2, b: Vector2, width: float, time: float, reveal: float, bright: float = 1.0,
		shadow: Color = Color(0, 0, 0, 0), shadow_size: float = 1.3) -> void:
	if instance and instance.decals:
		var n := instance.decals.strip_count()
		vfx_strip(tex, a, b, width, time, reveal, bright, shadow, shadow_size, true)
		instance.decals.mark_last_eased(n)


## 띠 밑 먹 윤곽만 (사임당 붓획 '먹 먼저', YiSwingStroke.paint): 칠함 곡선으로 reveal초에 그어짐.
static func vfx_ink_strip(tex: Texture2D, a: Vector2, b: Vector2, width: float, color: Color, life: float, reveal: float) -> void:
	if instance and instance.decals:
		instance.decals.ink_shadow.add_strip(tex, a, b, width, color, life, false, reveal, true)


## 칼질 띠 사임당 방식 (12-18 시제품): VfxDecals.swing.
static func vfx_swing(tex: Texture2D, a: Vector2, b: Vector2, width: float, bright: float, sw: SwingStripData) -> void:
	if instance and instance.decals and sw:
		instance.decals.swing(tex, a, b, width, bright, sw)


## 공통 타격감 수치 (Feedback이 없으면 기본값 → 테스트 안전).
static func feel_data() -> CombatFeelData:
	if instance and instance.feel:
		return instance.feel
	if _default_feel == null:  # Feedback가 없을 때(테스트·도구)도 같은 데이터 (붓 그림 포함)
		_default_feel = load(FEEL_PATH) as CombatFeelData
		if _default_feel == null:
			_default_feel = CombatFeelData.new()
	return _default_feel


static var _default_feel: CombatFeelData


## 기술이 부르는 화면 흔들림 (0~1).
static func shake(amount: float) -> void:
	if instance:
		instance.add_trauma(amount)


## 흔들림을 amount까지만 (더하지 않음, SkillDef.shake_once).
static func shake_to(amount: float) -> void:
	if instance:
		instance.trauma = maxf(instance.trauma, clampf(amount, 0.0, 1.0))


## 적 처치: 시체를 dir 쪽으로 날리고, 정예·보스면 슬로모션.
## posed = 몸이 쓰러져 남는다 (EnemyDeathPose): 시체를 날리지 않고, 사라질 때 enemy_dissolved가 죽음 모양을 터뜨린다.
static func enemy_died(e: Enemy, dir: Vector2, last_damage: int, posed: bool = false) -> void:
	if instance == null:
		return
	FeedbackKill.on_enemy_died(instance, e, dir, last_damage, posed)


## 쓰러진 몸이 사라지기 시작: 그 자리에 군대별 죽음 모양 + 먹 자국.
static func enemy_dissolved(e: Enemy) -> void:
	if instance and instance.kill_fx and e and e.data:
		instance.kill_fx.death_burst(e.global_position, e.data.death_style, e.data.is_boss or e.data.is_elite)


## 단추·인장 소리 (인트로·영웅 고르기·성장).
static func ui() -> void:
	if instance:
		instance.play(&"ui", 0.0)


## 단추 소리인데 곧 장면이 바뀐다 (다시 하기·전장 목록·나가기).
static func ui_leaving() -> void:
	if instance:
		FeedbackAudio.play_over_scene(instance, &"ui")


## 가벼운 맞음 (불길·독 늪, PlayerHurt.light): 흔들림 없이 작은 소리·짧은 진동만 (DeathBeatData).
static func player_light_hurt() -> void:
	if instance:
		var d := DeathBeatData.get_default()
		instance.play(d.light_sfx, d.light_sfx_gap, d.light_sfx_pitch)
		HapticPlayer.cue(instance, &"burn", d.light_haptic_ms, d.light_haptic_amp)


## share = 이번에 잃은 최대 체력 몫 (0~1). 맞으면 떼 소리가 잠깐 비키고, 크게 맞으면 낮은 쿵까지 (작은 맞음과 귀로도 다르게).
static func player_hurt(share: float = 0.0) -> void:
	if instance:
		instance.play(&"hurt", 0.0)
		BigMoment.fire(&"hurt_big" if share >= BigMomentData.get_default().hurt_big_share else &"hurt")
		instance.add_trauma(instance.feel.hurt_trauma)
		HapticPlayer.cue(instance, &"hurt", instance.feel.haptic_hurt_ms, instance.feel.haptic_hurt_amp)
