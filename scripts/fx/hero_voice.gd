class_name HeroVoice
extends Node
## 영웅 기합 (VoiceData, HeroData.voice): 내닫기 시작·4타 마무리(TAP 기술)·기술(모으기·반격)·맞음·쓰러짐.
## PlayerGroundFx 아래에 붙는다 (실제 판에서만 — 시뮬·시험 판에는 없다). 영웅이 바뀌면 PlayerGroundFx가 새로 붙인다.

var player: Player
var _caster: SkillCaster


func _ready() -> void:
	if player == null:
		return
	player.dash_started.connect(func(_d: Vector2) -> void: _say(&"dash"))
	player.hurt.connect(func(_a: int) -> void: _say(&"hurt"))
	if player.health:
		player.health.died.connect(func(_e: Node) -> void: _say(&"death"))


func _process(_delta: float) -> void:
	if _caster == null and player:  # SkillCaster는 영웅보다 늦게 붙을 수 있다
		_caster = player.get_node_or_null("SkillCaster") as SkillCaster
		if _caster:
			_caster.skill_started.connect(_on_skill)
			set_process(false)


func _on_skill(slot: SkillCaster.Slot, _d: SkillDef) -> void:
	match slot:
		SkillCaster.Slot.TAP:
			_say(&"finisher")  # TAP 기술 = 넷째 탭 마무리
		SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER:
			_say(&"skill")


func _say(use: StringName) -> void:
	var v := player.hero.voice if player and player.hero else null
	if v:
		v.say(player, use)
