class_name LowHpVignette
extends Node2D
## 낮은 체력 심장 소리 + 바닥 층 자리표. 화면 가장자리 번짐은 뺐다 (12-21 사용자 "체력 25% 아래 주변 몽글한거 빼":
## 그라디언트도 붓 얼룩도 그리지 않는다). 낮은 체력 알림은 체력 띠 빨강(HeroBadge·HeroHpBar, LowHpCue)과 진동.
## 노드는 남긴다: 바닥(Arena) 바로 위·무대 장치 바로 아래 자리라 하늘·갈래 바닥 같은 효과가 이 뒤에 끼워진다
## (Arena._ready, BossPilsalSky, BranchGround, ChargeBuildupFx). 그리지 않으니 그리기 호출 0.

@export var player: Player
## 숨 쉬는 주기(심장 소리 간격)는 HeroHpViewData.breath_period.
var data: HeroHpViewData = HeroHpViewData.get_default()
## 다음 심장 소리까지 남은 실제 초 (DeathBeatData.heartbeat_below 아래일 때만 센다).
var _beat_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	_heartbeat(delta / maxf(Engine.time_scale, 0.001))


## 체력이 낮으면 숨쉬기 한 번마다 낮은 북 한 번 (심장 소리, 16.1 안 '다'). 체력이 올라가거나 쓰러지면 멈춘다.
func _heartbeat(real_delta: float) -> void:
	var d := DeathBeatData.get_default()
	if not want_heartbeat(player, d.heartbeat_below):
		_beat_left = 0.0
		return
	_beat_left -= real_delta
	if _beat_left <= 0.0 and _beat_left > -d.heartbeat_wait_max and TellSound.speaking(d.heartbeat_yield):
		return  # 예고가 먼저: 잠깐 기다렸다 뛴다 (너무 늦으면 그냥 뛴다)
	if _beat_left <= 0.0:
		_beat_left = maxf(data.breath_period, 0.5)
		if Feedback.instance and not SoundSlots.play_key(SoundSlots.HEARTBEAT):
			Feedback.instance.play_db(d.heartbeat_sfx, d.heartbeat_db, d.heartbeat_pitch)


static func want_heartbeat(p: Player, below: float) -> bool:
	return below > 0.0 and p != null and p.health != null and not p.health.is_dead() and p.health.max > 0 \
		and float(p.health.current) / float(p.health.max) < below
