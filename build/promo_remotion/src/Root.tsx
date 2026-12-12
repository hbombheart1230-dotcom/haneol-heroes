import React from "react";
import { Composition } from "remotion";
import { Ad, AD_FRAMES } from "./Ad";
import { Ad15, AD15_FRAMES } from "./Ad15";
import { Cut, planFrames } from "./cut";
import { ad30, hero15 } from "./plans";
import { V7, frames7 } from "./v7";
import { V19, frames19 } from "./v19";
import { plan19, plan19v2, plan19v3, plan19v4 } from "./plan19";
import { plan15, plan15gw, plan15sa, plan15sj, plan30, plan30ost, plan30ost78, plan30ost79 } from "./plan7";

const V = { fps: 30, width: 1080, height: 1920 };

export const Root: React.FC = () => (
  <>
    <Composition id="V19v2" component={() => <V19 plan={plan19v2} />} durationInFrames={frames19(plan19v2)} {...V} />
    <Composition id="V19v3" component={() => <V19 plan={plan19v3} />} durationInFrames={frames19(plan19v3)} {...V} />
    <Composition id="V19v4" component={() => <V19 plan={plan19v4} />} durationInFrames={frames19(plan19v4)} {...V} />
    <Composition id="V19" component={() => <V19 plan={plan19} />} durationInFrames={frames19(plan19)} {...V} />
    <Composition id="V7-30" component={() => <V7 plan={plan30} />} durationInFrames={frames7(plan30)} {...V} />
    <Composition id="V7-30ost" component={() => <V7 plan={plan30ost} />} durationInFrames={frames7(plan30ost)} {...V} />
    <Composition id="V7-30ost78" component={() => <V7 plan={plan30ost78} />} durationInFrames={frames7(plan30ost78)} {...V} />
    <Composition id="V7-30ost79" component={() => <V7 plan={plan30ost79} />} durationInFrames={frames7(plan30ost79)} {...V} />
    <Composition id="V7-15" component={() => <V7 plan={plan15} />} durationInFrames={frames7(plan15)} {...V} />
    <Composition id="V7-15gw" component={() => <V7 plan={plan15gw} />} durationInFrames={frames7(plan15gw)} {...V} />
    <Composition id="V7-15sj" component={() => <V7 plan={plan15sj} />} durationInFrames={frames7(plan15sj)} {...V} />
    <Composition id="V7-15sa" component={() => <V7 plan={plan15sa} />} durationInFrames={frames7(plan15sa)} {...V} />
    <Composition id="Ad" component={Ad} durationInFrames={AD_FRAMES} {...V} />
    <Composition id="Ad15" component={Ad15} durationInFrames={AD15_FRAMES} {...V} />
    <Composition id="Ad30" component={() => <Cut plan={ad30} />} durationInFrames={planFrames(ad30)} {...V} />
    {["yi", "gw", "sj", "sa"].map((k) => (
      <Composition key={k} id={`Hero15-${k}`} component={() => <Cut plan={hero15(k)} />} durationInFrames={planFrames(hero15(k))} {...V} />
    ))}
  </>
);
