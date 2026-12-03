extends GdUnitTestSuite
## 탐침 (probe/manchuria-normal만): 놓침 점 하나만 (HH_SWEEP_STAGE·HH_SWEEP_MISS=0.25 …). 클라우드에서 점마다 job 하나로 나눠
## 판 수를 늘린다 (MissSweep.seeds, HH_SWEEP_SEED_BASE). [miss-run] 줄을 모아 밖에서 곡선·신뢰 구간을 낸다.


func after_test() -> void:
	BossSim.reset_globals()
	MissSweep.restore()


func test_point(timeout := 3600000) -> void:
	var old_size := get_tree().root.size
	if OS.get_environment("HH_VS_PORTRAIT") == "1":  # 세로 폰 (보이는 세계 330×587, 점검 세션 test_game_vs_sim_sim과 같게)
		get_tree().root.size = Vector2i(720, 1280)
	if OS.get_environment("HH_SWEEP_STAGE") != "":
		await MissSweep.point(self, OS.get_environment("HH_SWEEP_STAGE"), float(OS.get_environment("HH_SWEEP_MISS")))
	get_tree().root.size = old_size
	assert_bool(true).is_true()
