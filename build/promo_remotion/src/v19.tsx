// 19.0 세로 광고 (2026-12-09 "19 나오면 광고 세로로 하나 만들어줘"): 시험판 19.0 실제 판 녹화 (promo/ad-19 가지 promo19_ap.gd,
// 자동 조작 봇이 실제 속도로 한 판, 클라우드 30fps 고정 촬영 → public/v19/). 첫 2초 = 떼 한가운데 베기, 끝 = 제목 + 모집.
// 게임 소리는 녹화에 없어 sfx/ 게임 효과음을 맞춰 깐다. 음악 = 게임 음악 (sfx/ost_chorus → 우두머리 컷부터 sfx/ost_boss).
import React from "react";
import { AbsoluteFill, Audio, OffthreadVideo, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import { Clip, Flash, InkBar, Slam, useShake } from "./fx";
import { HERO_NAMES, NameMark } from "./namemark";
import { Band, TOP_Y, Thumb } from "./parts";
import { Recruit } from "./recruit";
import { SLOT_END } from "./slots";
import { Fx } from "./sound7";

const s = (x: number) => Math.round(x * 30);

export type Shot19 = {
  src: string; from: number; len: number; top?: string; bottom?: string; color?: string;
  fx?: Fx[]; punch?: number; flash?: boolean; textAt?: number; frame?: "right" | "letterbox"; thumb?: { kind: "drag" | "flick"; at: number }[];
};
export type Plan19 = { shots: Shot19[]; bossShot: number; title: number; recruit: number; mid?: string };

export const frames19 = (p: Plan19) => s(p.shots.reduce((a, x) => a + x.len, 0) + p.title);

// 가로 제미나이 영상 (1280x720) 세로로: right = 높이에 맞춰 오른쪽 끝에 붙여 자름 (표시가 오른쪽 아래라 남는다),
// letterbox = 흐린 같은 영상 위에 통째로 가운데 (표시 그대로). 세로 영상은 통째로.
const Wide: React.FC<{ src: string; from: number; mode: "right" | "letterbox" }> = ({ src, from, mode }) => {
  const f = useCurrentFrame();
  const z = 1 + 0.03 * f / 60;
  const v = (style: React.CSSProperties) => <OffthreadVideo src={staticFile(src)} startFrom={Math.round(from * 30)} muted style={style} />;
  if (mode === "right") {
    return (
      <AbsoluteFill style={{ overflow: "hidden", backgroundColor: "black" }}>
        <AbsoluteFill style={{ transform: `scale(${z})`, transformOrigin: "100% 100%" }}>
          {v({ position: "absolute", height: 1920, width: 3413, left: 1080 - 3413, top: 0, maxWidth: "none" })}
        </AbsoluteFill>
      </AbsoluteFill>
    );
  }
  return (
    <AbsoluteFill style={{ overflow: "hidden", backgroundColor: "black" }}>
      {v({ position: "absolute", height: 1920, width: 3413, left: (1080 - 3413) / 2, top: 0, maxWidth: "none", filter: "blur(28px) brightness(0.5)" })}
      <div style={{ position: "absolute", left: 0, top: 656, width: 1080, height: 608 }}>
        {v({ width: 1080, height: 608 })}
      </div>
    </AbsoluteFill>
  );
};

const View: React.FC<{ shot: Shot19 }> = ({ shot }) => {
  const f = useCurrentFrame();
  const at = shot.punch === undefined ? -99 : s(shot.punch);
  const shake = useShake(at, shot.punch === undefined ? 0 : 14, 8);
  const punch = shot.punch === undefined ? 1 : interpolate(f, [at, at + 4, at + 12], [1, 1.05, 1.0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const ta = s(shot.textAt ?? 0.1);
  return (
    <AbsoluteFill>
      <AbsoluteFill style={{ transform: `${shake} scale(${punch})` }}>
        {shot.frame ? <Wide src={shot.src} from={shot.from} mode={shot.frame} /> : <Clip src={shot.src} from={shot.from} zoomFrom={1} zoomTo={shot.src.startsWith("gem/") ? 1 : 1.03} />}
      </AbsoluteFill>
      {shot.flash !== false && <Flash frames={4} peak={0.3} />}
      <Sequence from={ta} layout="none">
        {shot.top && (HERO_NAMES.includes(shot.top) ? <NameMark text={shot.top} y={TOP_Y} /> : <Band text={shot.top} pos="top" size={84} color={shot.color} />)}
        {shot.bottom && <Band text={shot.bottom} pos="bottom" at={2} size={78} color={shot.color} />}
      </Sequence>
      {(shot.thumb ?? []).map((t, i) => <Thumb key={i} kind={t.kind} at={s(t.at)} />)}
    </AbsoluteFill>
  );
};

const Title: React.FC<{ len: number; recruit: number; mid?: string }> = ({ len, recruit, mid }) => {
  const f = useCurrentFrame();
  const black = interpolate(f, [s(len) - 9, s(len)], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <AbsoluteFill>
      {/* 제미나이 영상: 통째로 (자르거나 키우지 않음, 표시 그대로) */}
      <Clip src={SLOT_END.src} from={SLOT_END.from} zoomFrom={1} zoomTo={1} />
      <AbsoluteFill style={{ background: "radial-gradient(ellipse at center, rgba(0,0,0,0.05) 30%, rgba(0,0,0,0.6) 100%)" }} />
      <Flash frames={6} peak={0.5} />
      <InkBar at={2} y={320} h={230} />
      <Slam text="한얼: 영웅들" at={4} y={360} size={150} />
      <Recruit at={s(recruit)} mid={mid} />
      <AbsoluteFill style={{ backgroundColor: "black", opacity: black }} />
    </AbsoluteFill>
  );
};

const wav = (n: string) => staticFile(`sfx/${n}.${n.startsWith("step") ? "wav" : "ogg"}`);

export const V19: React.FC<{ plan: Plan19 }> = ({ plan }) => {
  let at = 0;
  const placed = plan.shots.map((shot) => { const from = at; at += shot.len; return { shot, from }; });
  const titleAt = at;
  const total = titleAt + plan.title;
  const bossAt = placed[plan.bossShot].from;
  const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;
  const X = 8;
  const cues = placed.flatMap(({ shot, from }) => (shot.fx ?? []).filter(([, o]) => o < shot.len).map(([n, o, v]) => ({ n, t: from + o, v })));
  cues.push({ n: "e_heavy_1", t: titleAt + 0.13, v: 0.9 }, { n: "confirm_kill_1", t: titleAt + 0.15, v: 0.5 });
  return (
    <AbsoluteFill style={{ backgroundColor: "black" }}>
      {placed.map(({ shot, from }, i) => (
        <Sequence key={i} from={s(from)} durationInFrames={s(from + shot.len) - s(from)}><View shot={shot} /></Sequence>
      ))}
      <Sequence from={s(titleAt)}><Title len={plan.title} recruit={plan.recruit} mid={plan.mid} /></Sequence>
      {cues.map((c, i) => <Sequence key={`fx${i}`} from={s(c.t)}><Audio src={wav(c.n)} volume={c.v * 0.45} /></Sequence>)}
      <Sequence durationInFrames={s(bossAt) + X}>
        <Audio src={staticFile("sfx/ost_chorus.ogg")} loop volume={(f) => 0.9 * interpolate(f, [0, 6, s(bossAt), s(bossAt) + X], [0.6, 1, 1, 0], clamp)} />
      </Sequence>
      <Sequence from={s(bossAt)}>
        <Audio src={staticFile("sfx/ost_boss.ogg")} volume={(f) => 0.9 * interpolate(f, [0, X, s(total - bossAt) - 36, s(total - bossAt)], [0.3, 1, 1, 0], clamp)} />
      </Sequence>
    </AbsoluteFill>
  );
};
