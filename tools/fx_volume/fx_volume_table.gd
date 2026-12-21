class_name FxVolumeTable
extends Resource
## 영웅 기술 효과 볼륨 기준표 (FxVolumeMeter로 잰 값): 칸 = 성장 단계 0~4, 값 = 영웅 4명 × 기술 4개의 가운데 값 (평균은 사임당 4번 한 기술이 끌어 올렸다).
## 적 효과 등급 규칙 (12-21 메인): 정예 = 1단계, 중장 = 2, 대장 = 3 (보통), 어려움·지옥은 +1 (최대 4).
## 표 다시 재기: docs/fx_volume.md.

const DEFAULT_PATH := "res://tools/fx_volume/hero_fx_volume.tres"

@export var peak := PackedFloat32Array([0, 0, 0, 0, 0])
@export var mean := PackedFloat32Array([0, 0, 0, 0, 0])
@export var vis := PackedFloat32Array([0, 0, 0, 0, 0])
@export var hold := PackedFloat32Array([0, 0, 0, 0, 0])
@export var inten := PackedFloat32Array([0, 0, 0, 0, 0])
@export var volume := PackedFloat32Array([0, 0, 0, 0, 0])
## 잰 날·가지·SHA (기록).
@export var measured_at := ""


static func get_default() -> FxVolumeTable:
	return load(DEFAULT_PATH) as FxVolumeTable


## 적 데이터 → 비교할 영웅 단계 (정예 1 · 중장 2 · 대장 3, 어려움·지옥 +1, 최대 4). 일반 적 0.
static func tier_for(d: EnemyData, mode: int) -> int:
	var t := 0
	if d.is_boss:
		t = 3
	elif d.boss_feel:
		t = 2
	elif d.is_elite:
		t = 1
	return mini(t + (1 if mode > 0 else 0), 4)


## 요약(FxVolumeMeter.summary)을 그 단계 기준 대비 % 로 (넓이 최고·평균, 시간, 진하기, 볼륨).
func percent(s: Dictionary, tier: int) -> Dictionary:
	var out := {}
	for k in ["peak", "mean", "vis", "hold", "inten", "volume"]:
		var ref := float((get(k) as PackedFloat32Array)[tier])
		out[k] = 100.0 * float(s[k]) / ref if ref > 0.0 else 0.0
	return out


func percent_line(s: Dictionary, tier: int) -> String:
	var p := percent(s, tier)
	return "vs hero t%d: volume %.0f%% (peak %.0f%% mean %.0f%% hold %.0f%% inten %.0f%%)" % [
		tier, p["volume"], p["peak"], p["mean"], p["hold"], p["inten"]]
