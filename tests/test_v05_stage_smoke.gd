extends GdUnitTestSuite
## 0.5 전장 뼈대 8곳 연기 시험 (임시 적으로): 물결 시뮬을 우두머리가 나올 때까지, 우두머리전을 한 판 끝까지 돌려
## 멈춤·오류·빠진 자원이 없는지 본다. 결과는 로그의 [v05-smoke] 줄과 마지막 표.
## 균형은 보지 않는다 (임시 적이라 값이 한산 그대로). 접촉 피해는 켠 판과 뺀 판 둘 다 (봇이 둘러싸여도 제자리라 접촉 쪽은 참고만).

const STAGES := ["myeongnyang_1597", "noryang_1598", "yodong_402", "silla_relief_400", "tsushima_1419",
	"four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]
const SEEDS := [11, 23, 37]
## 우두머리전 한도(초). 여기선 성장 안 한 영웅이라 v05 우두머리 시뮬(성장한 영웅, 200초)보다 느리다 — 기본 150초는
## 초충도2 사마귀가 바탕(f1614edb)부터 세 씨앗 모두, 노량은 보통 이어치기 뗀 뒤(12-05) 씨앗 37이 147.9초 → 넘음.
## 멈춤 점검이라 균형은 안 보므로 우두머리 시뮬과 같은 200초.
const BOSS_LIMIT := 300.0  # 230 → 300 (main 12-23): 기꺾을 필살의 답으로만 (사용자 12-23 "기꺾 12배는 너무 심해 줄여") — 패 없고 답 못 푸는 시험 영웅의 판이 1.2~2배 (224.6초 정상 종료 판 있음)
# 200 → 230 (메인 12-10 승인): 순신 1·2·3타 닿는 멈춤(맞춤 12-09)으로 처치 5~6% 느려져 노량 씨앗 23이 200초 끝 (19.0 178.5초)
## 시험 기준 변경 (메인 12-09 '다'): 명량 순신 우두머리 뼈대는 알림 줄만. 관문은 실제 게임 사람형 봇 (tools/sim/game_autopilot.gd,
## 명량 끝까지 12씨앗 보통 세로, 반드시 이김·우두머리전 시간 적음): 칼바람(반경 250) + 고친 봇 682b69e8 → miss 0% 12/12 승 평균 89.9초.
## 이 뼈대 판은 성장 없는 영웅 대 체력 1803 우두머리라 200초 안에 못 끝냄 (hp 372~554 남음, 칼바람 전엔 먼 물결로 잡음).
const INFO_ONLY := ["myeongnyang_1597/yi_sun_sin"]
## 노량만 360초 (메인 12-23): 순신 해룡참 조정으로 씨앗 23이 300초에 대장 체력 318 남음. 360에서도 안 끝나면 진짜 빨강.
const LONG_LIMIT := {"noryang_1598": 360.0}
## 주인 영웅별 [hero 파일, 붙는 거리, 탭 거리] (StageSim.HEROES와 같은 값).
var _rows: PackedStringArray = []
var _problems: PackedStringArray = []


func after_test() -> void:
	BossSim.reset_globals()


func _load(id: String) -> StageTheme:
	return ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme


func test_every_stage_loads_with_its_resources() -> void:
	for id in STAGES:
		var st := _load(id)
		assert_object(st).override_failure_message("불러오기 실패: " + id).is_not_null()
		assert_int(st.zones.size()).is_equal(3)
		assert_object(st.boss).is_not_null()
		assert_object(st.song).override_failure_message("노래 없음: " + id).is_not_null()
		assert_bool(ResourceLoader.exists(st.background_path)).override_failure_message("배경 없음: " + id).is_true()
		for z in st.zones:
			if z.background_path != "":
				assert_bool(ResourceLoader.exists(z.background_path)).override_failure_message("구역 배경 없음: " + id + " " + z.background_path).is_true()
		for part in [st.song.stage_takes[0], st.song.boss_takes[0]]:  # 곡 전체 (2장 새 곡엔 전주·후주 구간 없음)
			assert_object(part).override_failure_message("노래 구간 없음: " + id).is_not_null()
			assert_float(part.get_length()).is_greater(1.0)


func test_waves_reach_the_boss_without_stalling(timeout := 1200000) -> void:
	for id in STAGES:
		for s in SEEDS:
			for contact in [false, true]:
				var st := _load(id)
				var sim := StageSim.new(self)
				sim.contact = contact
				await sim.setup_stage(st, s)
				var r := sim.run_waves()
				var line := StageSim.stage_line("%s seed %d%s" % [id, s, "" if contact else " no-contact"], r)
				print("[v05-smoke] waves ", line)
				sim.free_all()
				if not contact:  # 막힘 기준은 접촉 없는 판 (test_stage_sim과 같다)
					var bad := ""
					if not r["boss"]:
						bad += " 우두머리 안 나옴"
					if (r["cleared"] as Array).size() != st.waves.waves.size():
						bad += " 물결 %d/%d" % [(r["cleared"] as Array).size(), st.waves.waves.size()]
					if r["stall"] >= 1.0:
						bad += " 멈춤 %.1f초" % r["stall"]
					if r["blocked"] != 0:
						bad += " 장애물 속 등장 %d" % r["blocked"]
					if bad != "":
						_problems.append("%s seed %d:%s" % [id, s, bad])
				_rows.append("%s seed %d %s | %s" % [id, s, "접촉" if contact else "무접촉", line])
	print("[v05-smoke] ===== 표 =====\n", "\n".join(_rows))
	assert_str("\n".join(_problems)).override_failure_message("뼈대 물결 문제:\n" + "\n".join(_problems)).is_empty()


const STUCK_SEC := 60.0  # 대장 체력이 이만큼 안 줄면 멈춘 싸움


func test_boss_fight_runs_to_an_end(timeout := 900000) -> void:
	var probs: PackedStringArray = []
	for id in STAGES:
		var st := _load(id)
		var h: Array = StageSim.HEROES.get(st.hero_hint, StageSim.HEROES["순신"])
		for s in SEEDS:
			var sim := BossSim.new(self)
			sim.use_hero("res://data/heroes/%s.tres" % h[0], h[1], h[2])
			var hero := ResourceLoader.load("res://data/heroes/%s.tres" % h[0], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
			await sim.setup(BossHpScale.for_hero(st.boss, hero), s)
			var r := sim.run(BossSim.Bot.DODGE, float(LONG_LIMIT.get(id, BOSS_LIMIT)))
			print("[v05-smoke] boss ", BossSim.line("%s seed %d" % [id, s], r))
			sim.free_all()
			# 이 시험의 뜻은 멈춘 싸움 잡기 (메인 12-25): 시간 안에 승패가 안 나도 대장 체력이 줄고 있으면 통과 (한도에 11초 남기고 통과하던 판이 흔들렸다)
			if float(r.get("nohit_max", 0.0)) >= STUCK_SEC:
				if INFO_ONLY.has("%s/%s" % [id, h[0]]):
					print("[v05-smoke] boss %s seed %d %s: 대장 체력이 안 줄어듦 — 알림만 (관문 아님, INFO_ONLY)" % [id, s, h[0]])
					continue
				probs.append("%s seed %d: 대장 체력이 %.0f초 동안 안 줄어듦 (멈춘 싸움)" % [id, s, float(r["nohit_max"])])
	assert_str("\n".join(probs)).override_failure_message("우두머리전 문제:\n" + "\n".join(probs)).is_empty()
