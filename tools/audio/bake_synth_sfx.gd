extends SceneTree
## 합성 효과음(SfxSynth)을 .wav 파일로 굽는다 → data/audio/sfx_bank.tres에 넣어 다른 소리처럼 뱅크로 낸다.
## godot --headless --path . -s res://tools/audio/bake_synth_sfx.gd -- <종류> <개수>
## 예: -- step 2 → assets/audio/sfx/step_1.wav, step_2.wav (합성의 잡음 부분이 달라 두 벌).


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var kind := StringName(args[0]) if args.size() > 0 else &"step"
	var count := int(args[1]) if args.size() > 1 else 2
	for i in count:
		var path := "res://assets/audio/sfx/%s_%d.wav" % [kind, i + 1]
		var err := SfxSynth.make(kind).save_to_wav(ProjectSettings.globalize_path(path))
		print("%s %s" % [path, error_string(err)])
	quit()
