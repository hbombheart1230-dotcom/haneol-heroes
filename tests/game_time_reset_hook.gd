class_name GameTimeResetHook
extends GdUnitTestSessionHook
## 공용 스위트 시작 훅 (19.2.1): 스위트마다 before() 전에 GameTime 멈춤·시각 공급자·엔진 배율을 되돌린다.
## GameTime은 정적 상태라 앞 스위트가 건 멈춤(와키 A BossPresence의 맞힘 멈춤 0.05·예고 느림 0.7)이나
## 남겨 둔 시각 공급자(판 시각·고정 0)가 다음 스위트로 새면 Engine.time_scale이 낮은 채로 남아
## move_and_slide 거리가 줄었다 (test_gwanggaeto_third_pull 1.25px, 기대 20~26).
## 이번 판 난이도(SkillGrowthData.mode)도 되돌린다 (34): main 장면을 띄운 스위트가 보통(한 줄 셋)을 남기면 다음 스위트의 넓게 4장이 3장으로 셈해졌다 (test_glyph_wide_band).
## project.godot의 gdunit4/hooks/session_hooks에 등록한다.


func _init() -> void:
	super("GameTimeReset", "스위트마다 GameTime 멈춤·시각 공급자·엔진 배율 초기화")


func startup(session: GdUnitTestSession) -> GdUnitResult:
	session.test_event.connect(_on_event)
	return GdUnitResult.success()


func shutdown(_session: GdUnitTestSession) -> GdUnitResult:
	return GdUnitResult.success()


func _on_event(event: GdUnitEvent) -> void:
	if event.type() == GdUnitEvent.TESTSUITE_BEFORE:
		var left := leftover()
		if left != "":
			print("[game-time-reset] %s: %s" % [event.suite_name(), left])  # 앞 스위트가 남긴 것 (원인 찾기용 한 줄)
		reset()


## 남은 상태 설명 (깨끗하면 ""): 남은 멈춤 ms·엔진 배율·시각 공급자.
static func leftover() -> String:
	var parts: PackedStringArray = []
	if GameTime.is_stopped():
		parts.append("stop %dms left x%.2f" % [GameTime._stop_until_ms - GameTime.now_ms(), GameTime._stop_scale])
	if not is_equal_approx(Engine.time_scale, 1.0):
		parts.append("time_scale %.2f" % Engine.time_scale)
	if GameTime.clock.is_valid():
		parts.append("clock set")
	if SkillGrowthData.mode != -1:
		parts.append("mode %d" % SkillGrowthData.mode)
	return ", ".join(parts)


## 스위트 시작 상태: 실제 시각, 멈춤·묶기·기록 없음, 기준 배율 1.
static func reset() -> void:
	GameTime.clock = Callable()
	GameTime.reset_all()
	Engine.time_scale = 1.0
	SkillGrowthData.mode = -1
	InputSensitivity.pin_normal()  # 내닫기 감도·기 모으기 시작: PC의 settings.cfg가 시험을 흔들지 않게 (판정은 보통 고정)
