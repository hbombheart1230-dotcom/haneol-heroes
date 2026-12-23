class_name FrameLogShare
extends RefCounted
## "기록 보내기" (설정 화면, 디버그 빌드만): 최근 프레임 기록을 한 파일로 묶어 안드로이드 공유창으로 넘긴다.
## 받는 사람·앱은 사용자가 고른다. 새 권한 없음: Godot 틀에 이미 있는 FileProvider(<앱 이름>.fileprovider,
## 앱 안 files 폴더)로 그 파일 하나만 읽게 해 준다. 자바 호출은 엔진의 AndroidRuntime·JavaClassWrapper.

const FILE := "hh_framelog.txt"
## 너무 커지지 않게: 새 기록부터 이 크기까지만 담는다.
const MAX_CHARS := 2000000
const LABEL := "기록 보내기"


static func available() -> bool:
	return FrameLog.enabled()


## 최근 기록(새것부터)을 한 파일로 — 프레임 기록, 맞은 기록(HitRecordLog), 손가락 기록(TouchLog). 보낼 기록이 없거나 못 쓰면 "".
static func bundle() -> String:
	var text := ""
	for d: String in [FrameLog.dir, HitRecordLog.dir, TouchLog.dir]:
		var names := Array(DirAccess.get_files_at(d)).filter(
			func(n: String) -> bool: return n.begins_with("run_") and n.ends_with(".csv"))
		names.sort()
		names.reverse()
		for n in names:
			var one := "## %s/%s\n%s\n" % [d.get_file(), n, FileAccess.get_file_as_string(d.path_join(n))]
			if text != "" and text.length() + one.length() > MAX_CHARS:
				break
			text += one
	if text == "":
		return ""
	var path := FrameLog.dir.path_join(FILE)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(text)
	f.close()
	return path


## 공유창을 연다. 열었으면 "", 아니면 단추에 잠깐 보일 까닭.
static func send() -> String:
	var path := bundle()
	if path == "":
		return "기록 없음"
	if not Engine.has_singleton("AndroidRuntime"):
		return "보낼 수 없음"
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var intents = JavaClassWrapper.wrap("android.content.Intent")
	var files = JavaClassWrapper.wrap("java.io.File")
	var provider = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	if activity == null or intents == null or files == null or provider == null:
		return "보낼 수 없음"
	var uri = provider.getUriForFile(activity, "%s.fileprovider" % activity.getPackageName(),
		files.File(ProjectSettings.globalize_path(path)))
	if uri == null:
		return "보낼 수 없음"
	var intent = intents.Intent()
	intent.setAction(intents.ACTION_SEND)
	intent.setType("text/plain")
	intent.putExtra(intents.EXTRA_STREAM, uri)
	intent.addFlags(intents.FLAG_GRANT_READ_URI_PERMISSION)  # 고른 앱이 이 파일만 읽게
	var chooser = intents.createChooser(intent, LABEL)
	activity.startActivity(chooser if chooser != null else intent)
	return ""
