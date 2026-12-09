class_name DeflectOld
extends RefCounted
## 짝 측정·전후 그림의 '전' (test/19.0 튕겨내기 값): HH_AP_DEFLECT_OLD=1이면 공유 ArrowDeflectData를 예전 값으로 (시험 판만, 게임 파일은 그대로).
## 자동 조작(game_autopilot)과 전후 gif(deflect_chain_gif)가 같이 쓴다.


static func apply_if_asked() -> void:
	if OS.get_environment("HH_AP_DEFLECT_OLD") != "1":
		return
	var d := ArrowDeflect.get_default()
	d.grunt_kill = false
	d.chain_count = 0
	d.chain_stagger = 0.0
	d.dash_catch_px = 0.0
	d.hard_frac = 0.0
	d.hard_stagger = 0.0
	d.mid_stagger = 0.0
	d.mid_stagger_cd = 0.0
	d.chain_melee = false
	d.hop_pitch_step = 0.0
	d.flash_len = 0.0
	d.label_times = 1
	d.speed = 1100.0
	d.elite_mult = 0.5
	d.length = 140.0
	d.width = 34.0
	d.cue_stop = 0.08
	d.hit_shake = 0.3
	d.first_label = "튕겨내기"
