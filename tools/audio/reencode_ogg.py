"""이미 잘라 둔 ogg 구간(전주·후주·반주·메뉴 곡)을 게임 음질(cut_song.OGG_LEVEL)로 다시 쓴다.

  python tools/audio/reencode_ogg.py <ogg 파일>...

곡 전체(full/)는 원곡 mp3에서 prepare_full_songs.py로 다시 만든다. 이 도구는 원곡에서 다시 자르기 어려운
구간 파일용: 지금 ogg를 풀어 같은 샘플 수 그대로 다시 쓰므로 반복 이음새·길이·음량이 바뀌지 않는다.
사용자 12-07: 128 → 96kbps. 다시 쓰기 전 128kbps 원본은 저장소 밖에 보관한다 (build/music_backup_128k_12-07/).
"""
import os
import sys

import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
from cut_song import write_ogg  # noqa: E402


def main() -> None:
    for path in sys.argv[1:]:
        x, sr = sf.read(path, always_2d=True)
        before = os.path.getsize(path)
        write_ogg(path, x, sr)
        n = sf.info(path).frames
        if n != len(x):
            raise SystemExit(f"{path}: 샘플 수가 바뀜 {len(x)} -> {n}")
        print(f"{path}: {before / 1024:.0f}KB -> {os.path.getsize(path) / 1024:.0f}KB ({n} 샘플 그대로)")


if __name__ == "__main__":
    main()
