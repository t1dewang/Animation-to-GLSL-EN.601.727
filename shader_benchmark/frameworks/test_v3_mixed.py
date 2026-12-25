"""V3 · Offline tests for the mixed-frame RefineMap and ParamSearch drivers."""
from importlib import import_module
from io import StringIO
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

import run_agent
from shader_tools import image_item, text_item
from . import refinemap_v3_mixed, paramsearch_v3_mixed
from .mixed_sampling import MixedFrames

v3 = import_module(".v3_driver", __package__)


def frames(n=144):
    return MixedFrames(f"{n} public frames over a clip")


def solid(v):
    return Image.new("RGB", (16, 9), (v,v,v))


class SamplingTest(unittest.TestCase):
    def test_sizes_coverage_and_pairs(self):
        for n in (144, 240, 252, 444):
            plan = frames(n)
            self.assertEqual(len(plan.overview),24)
            plan.seen.update(plan.overview)
            plan.motion = plan.panel(24)
            plan.seen.update(plan.motion)
            self.assertEqual(len(plan.seen),48)
            for rev, count in enumerate([18,18,18,18,24]):
                ids = plan.render_ids(rev)
                self.assertEqual(len(ids), count)
                self.assertTrue(plan.accepts(ids,ids))
                self.assertEqual(sorted(plan.seen.intersection(ids)),plan.fixed)
                plan.seen.update(ids)

    def test_content_drives_selection(self):
        a,b = frames(),frames()
        for plan,cut in [(a,32),(b,100)]:
            items = [image_item(solid(0 if i<cut else 255)) for i in plan.overview]
            plan.observe(plan.overview, items, overview=True)
            self.assertLessEqual(min(abs(i-cut) for i in set(plan.motion)-set(plan.fixed)),4)
        self.assertNotEqual(a.motion,b.motion)
        self.assertEqual(a.fixed,b.fixed)

    def test_model_choice(self):
        plan = frames()
        ids = plan.render_ids(0)
        static = set(plan.fixed)
        dynamic = sorted(set(ids)-static)
        free = next(i for i in range(120) if set(range(i,i+6)).isdisjoint(ids))
        for amount in [2,4,6]:
            changed = sorted(plan.fixed+dynamic[amount:]+list(range(free,free+amount)))
            self.assertEqual(plan.accepts(changed,ids),amount<=4)
        self.assertTrue(plan.accepts(ids[::-1],ids))
        self.assertFalse(plan.accepts(ids[:-1]+[ids[0]],ids))
        self.assertFalse(plan.accepts(ids[:-1]+[144],ids))
        self.assertFalse(plan.accepts([i if i != plan.fixed[0] else free for i in ids],ids))

    def test_dynamic_errors_do_not_rank_candidates(self):
        a,b = frames(),frames()
        ids = a.render_ids(0)
        extra = sorted(set(ids)-set(a.fixed))
        def evaluate(plan, k, search):
            pairs = {i:(solid(0),solid(255 if i==k else 0)) for i in ids}
            return plan.feedback(pairs,search)[2]
        x,y=evaluate(a,extra[0],True), evaluate(b,extra[-1],False)
        self.assertEqual(x["loss"],0)
        self.assertEqual(x["reference_sha256"],y["reference_sha256"])
        self.assertEqual(x["loss"],y["loss"])
        self.assertEqual(x["ids"],a.fixed)
        self.assertIn(extra[-1],y["heatmap_ids"])
        self.assertNotEqual(a.render_ids(1), b.render_ids(1))
        self.assertGreater(evaluate(frames(),a.fixed[0],True)["loss"],0)

    def test_short_clip(self):
        for n in (1,2,5,20):
            plan=frames(n)
            self.assertTrue(set(plan.overview)<=set(range(n)))
            for rev in (0,4):
                ids=plan.render_ids(rev)
                self.assertTrue(plan.accepts(ids,ids))
                pairs={i:(solid(0),solid(0)) for i in ids}
                plan.feedback(pairs,False)


class TinyBench:
    sampling_description = "144 public frames over a 12-second clip"
    timeline_description = "open"
    submitted = False
    source = ""

    def call(self, name, args):
        if name == v3.RENDER:
            pair = image_item(Image.new("RGB", (1280,360)))
            return [pair for _ in args["frame_ids"]]
        if name == v3.READ:
            return [text_item(self.source)]
        if name == v3.VIEW:
            return [image_item(solid(i)) for i in args["frame_ids"]]
        if name == v3.SUBMIT:
            self.submitted = True
            return [text_item("Submission sealed.")]
        if name == v3.WRITE:
            self.source = args["source"]
        else:
            old = args["old_text"]
            if self.source.count(old) != 1:
                raise ValueError("bad patch")
            self.source = self.source.replace(old,args["new_text"])
        return [text_item("Candidate saved.")]


class MixedLoopTest(unittest.TestCase):
    def simulate(self, driver, batch):
        state=dict(status="running", input_tokens=0, output_tokens=0)
        bench=TinyBench()
        config=dict(model="offline",reasoning_effort="medium",max_calls=16)
        first="shader text "*12+"value=0;"

        def respond(body):
            step=state["policy"]["steps"][-1]
            phase=step["phase"]
            names=step["tools"] if batch else step["tools"][:1]
            ids=step.get("requested_frames")
            if ids:
                self.assertIn(str(ids),str(body))
            if phase=="draft":
                self.assertEqual(sum(i["type"]=="input_image" for i in body["input"][0]["content"]),48)
            calls=[]
            for name in names:
                args={}
                if name==v3.VIEW:
                    args={"frame_ids":ids}
                elif name==v3.WRITE:
                    args={"source":first}
                elif name==v3.EDIT:
                    if phase=="restore":
                        args=v3.restore_patch(bench.source,first)
                    else:
                        old=bench.source.split("=")[-1]
                        args=dict(old_text="="+old,new_text=f"={step['turn']};")
                elif name==v3.RENDER:
                    args=dict(frame_ids=ids,view="side_by_side")
                calls.append(dict(type="function_call",name=name,arguments=json.dumps(args),
                                  call_id=f"{step['turn']}-{name}"))
            return dict(status="completed",output=calls)
        with tempfile.TemporaryDirectory(dir=Path(__file__).parent) as tmp:
            session=run_agent.Session(config,bench,Path(tmp),state,StringIO())
            with patch.object(run_agent,"api_call",side_effect=respond),patch.object(run_agent,"say"):
                driver.run(session)
        self.assertTrue(bench.submitted)
        self.assertLessEqual(session.turn,16)
        f=state["policy"]
        self.assertEqual(f["sampling"],"mixed")
        self.assertEqual(f["steps"][-1]["tools"],[v3.SUBMIT])
        self.assertEqual([len(o["frames"]) for o in f["observations"][:5]],[18,18,18,18,24])
        self.assertEqual(f["validation"],f["observations"][4]["frames"])
        for obs in f["observations"]:
            self.assertEqual(obs["stats"]["ids"],f["panel"])
            self.assertEqual(len(obs["frames"])-6,len(obs["stats"]["dynamic_ids"]))
        if driver==paramsearch_v3_mixed:
            self.assertTrue(f["final_matches_best"])
            self.assertEqual(bench.source,first)
        else:
            self.assertEqual(len(f["observations"][0]["stats"]["heatmap_ids"]),6)

    def test_session(self):
        for driver in (paramsearch_v3_mixed,refinemap_v3_mixed):
            for batch in (False,True):
                with self.subTest(driver=driver.__name__,batch=batch):
                    self.simulate(driver,batch)


if __name__ == "__main__":
    unittest.main()
