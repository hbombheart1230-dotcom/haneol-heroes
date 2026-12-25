extends GdUnitTestSuite
## 시험판 기록 폴더 정리 (12-25): 오래된 것부터 지우되 개수 40·폴더 크기 상한 안, 가장 새 파일은 남는다.

const DIR := "user://test_log_prune"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for n in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(n))


func _write(name: String, bytes: int) -> void:
	var f := FileAccess.open(DIR.path_join(name), FileAccess.WRITE)
	f.store_string("x".repeat(bytes))
	f.close()


func test_keeps_forty_newest_files() -> void:
	for i in 45:
		_write("run_%03d.csv" % i, 10)
	assert_int(LogPrune.prune(DIR)).is_equal(5)
	var left := Array(DirAccess.get_files_at(DIR))
	left.sort()
	assert_int(left.size()).is_equal(40)
	assert_str(left[0]).is_equal("run_005.csv")


func test_size_cap_drops_oldest_but_keeps_the_newest() -> void:
	for i in 5:
		_write("run_%03d.csv" % i, 1000)
	assert_int(LogPrune.prune(DIR, 40, 2500)).is_equal(3)  # 5000 → 2000 이하가 될 때까지 오래된 것부터
	var left := Array(DirAccess.get_files_at(DIR))
	left.sort()
	assert_array(left).is_equal(["run_003.csv", "run_004.csv"])
	assert_int(LogPrune.prune(DIR, 40, 10)).is_equal(1)  # 하나 남으면 크기가 넘어도 가장 새 것은 둔다
	assert_int(DirAccess.get_files_at(DIR).size()).is_equal(1)


func test_other_files_are_left_alone() -> void:
	_write("notes.txt", 10)
	_write("run_001.csv", 10)
	assert_int(LogPrune.prune(DIR, 0, 1000000)).is_equal(0)  # 하나만 남은 규칙: 지울 것 없음
	assert_bool(FileAccess.file_exists(DIR.path_join("notes.txt"))).is_true()
