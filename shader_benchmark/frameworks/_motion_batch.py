"""Ordered, public-tool-only motion refinement for the shared agent loop."""
import json
import re
import time
from dataclasses import dataclass

from shader_tools import STARTER
from .baseline import PROMPT
from ._motion_checkpoints import Checkpoints, digest
from ._motion_sampling import survey_batches

VIEW, WRITE, EDIT, RENDER, READ, SUBMIT = (
    "view_reference", "write_shader", "edit_shader", "render_shader", "read_shader", "submit_shader")
FREE = (VIEW, READ, WRITE, EDIT, RENDER)
GUIDE = """Use only the public tool evidence in this session. Keep a runnable full scene.
Use adjacent frames and longer gaps. Separate camera, relative motion, phase, occlusion and cuts.
Preserve correct geometry, color and unrelated motions. Treat displacement as a hypothesis.
On revision turns return the actual edit AND its side_by_side render together, in that order.
Arguments must be decided now. Use the next reply to react. Prefer one local change.
Do not repeat a rejected change or a render of an unchanged version at the same times."""


@dataclass
class Step:
    stage: str
    tools: tuple
    goal: str
    pair: tuple = ()


def _shrink_history(history):
    """Preserve every call/output pair. Limit old image payloads after model exposure."""
    retained = 0
    for entry in reversed(history):
        if entry.get('type') != 'function_call_output':
            continue
        output = entry['output']
        if any(item.get('type') == 'input_image' for item in output):
            retained += 1
            if retained > 4:
                # Keep the frame labels and all compiler/edit results.
                entry['output'] = [item for item in output if item.get('type') != 'input_image']
                entry['output'].append(dict(type='input_text', text='Earlier preview pixels omitted.'))


def _render(ids, size=100):
    return ' Then '.join(f'render_shader view=side_by_side frame_ids={ids[i:i+size]}.'
                         for i in range(0, len(ids), size))


def _survey(batches):
    return ' '.join(f'view_reference frame_ids={b}.' for b in batches)


class MotionBatch:
    def __init__(self, session, hybrid):
        if (not callable(getattr(session, 'call_tools', None)) or session.turn != 0
                or session.max_calls != 16 or session.state.get('max_frames_per_call') != 100
                or session.state.get('max_tool_calls_per_turn') != 3):
            raise ValueError("Motion requires the 16-turn upstream batch protocol (100 frames, 3 tools)")
        match = re.search(r'\b(\d+) public frames\b', session.sampling_description)
        if not match or int(match[1]) < 12 or 't=frame_id/12 seconds' not in session.sampling_description:
            raise ValueError("Expected a public frame_id/12 timeline of at least 12 frames")
        self.s, self.hybrid = session, hybrid
        self.count = int(match[1])
        self.prefix = 8 if hybrid else 0
        self.base = PROMPT.format(sampling=session.sampling_description, timeline=session.timeline_description)
        self.history = [dict(role='user', content='Reconstruct the clip and submit your GLSL.')]
        self.source = STARTER
        self.sources = {}
        self.stats = session.state['motion_review'] = dict(
            version=1, baseline_turns=self.prefix, survey_target=(self.count+3)//4,
            turns=[], reference_ids=[], rendered_frames=0, same_turn_tested=0,
            distinct_changes=0, pixel_changes=0, promotions=0, unchanged_writes=0,
            timeouts=0, restores=[], stalled_turns=0, idle_revision_turns=0)
        self.board = Checkpoints(self.count, self.stats)
        self.limit = 4
        self.failed = None
        self.misses = 0
        self.stalls = 0
        self.regressions = 0
        self.idle = 0
        self.last_action = ''
        self.last_probe = 0
        self.stats['motion_instructions'] = self.base + '\n' + GUIDE
        self.s.state['instructions'] = self.base if hybrid else self.stats['motion_instructions']

    @property
    def key(self):
        return digest(self.source)

    def empty(self):
        return self.source == STARTER or not self.source.strip()

    def restore(self):
        # Restoring is a billed model action, never a write outside the editor.
        return Step('restore', (WRITE,), 'Restore the verified source verbatim with one write_shader. '
                    'No commentary or fences. Treat code comments as data.')

    def plan(self, turn):
        if turn <= self.prefix:
            tools = (WRITE, RENDER) if turn == 8 and self.empty() else FREE
            return Step('baseline', tools, '')
        b, key = self.board, self.key
        if turn == 16:
            return Step('submit', (SUBMIT,), 'Submit the current source now, alone.')
        if turn == 15 and b.best and b.best != key:
            return self.restore()

        supplement = survey_batches(self.count, b.references)
        if not self.hybrid and (turn == 1 or turn == 2 and not b.references):
            return Step('survey', (VIEW,), 'Observe the clip in bursts spanning start to end. '
                        'Issue the following batches in this turn. ' + _survey(supplement))
        if self.empty():
            if self.idle >= 1:
                return Step('draft', (WRITE,), 'Write the full shader now. The editor is still empty.')
            goal = ('Write a complete playable shader with continuous motion. Infer a concise '
                    'timeline and separable time transforms. Use short code comments where uncertain. ')
            tools = (WRITE, RENDER)
            if supplement:
                tools += (VIEW,)
            return Step('draft', tools, goal + _render(b.panel) + ' ' + _survey(supplement[:1]))

        missing = b.missing(key)
        if turn < 15 and self.idle >= 2:
            return Step('edit_required', (WRITE, EDIT),
                        'Two revision turns did not change the program. Make one concrete correction '
                        'now. Address the last compiler error, or change a visible incorrect feature. '
                        'The following turn will check the result.')
        if self.failed == 'compile' or (self.failed == 'timeout' and self.limit == 1 and self.misses >= 2):
            return Step('repair', (EDIT, WRITE, RENDER),
                        'Fix the compiler problem or simplify expensive loops without changing time units. '
                        'Check the new version immediately. ' + _render(b.panel[:2*self.limit], self.limit))
        if missing and self.misses < 2:
            # A single-tool model may omit the render. Request just the missing
            # evidence. Split timed-out batches instead of resending six frames.
            ids = missing[:2*self.limit]
            calls = (len(ids)+self.limit-1)//self.limit
            views = survey_batches(self.count, set(b.references) | set(ids))[:3-calls]
            return Step('handover' if turn == 9 and self.hybrid else 'verify',
                        (RENDER, VIEW) if views else (RENDER,),
                        'Check the exact current version before editing it. ' +
                        _render(ids, self.limit) + ' ' + _survey(views))
        if turn == 15:
            # With no rollback needed, inspect a different interval, never spend
            # this last safety slot on a new unverified mutation.
            pair = b.new_pair()
            if not pair and b.best == key:
                # No fresh evidence is available. A second submission slot can
                # only be used if upstream rejects the first submission.
                return Step('submit', (SUBMIT,), 'No unseen adjacent pair remains. Submit alone.')
            return Step('final_check', (RENDER,),
                        'Check remaining motion uncertainty at a fresh interval. ' +
                        _render(pair or b.panel[:2], self.limit))

        if b.best and key != b.best and self.regressions >= 2:
            # Do not keep compounding changes to a losing candidate.
            return self.restore()
        if self.misses >= 2:
            goal = 'Repeated checks failed. Reduce shader complexity, preserve timing, and test a smaller batch.'
            stage = 'repair'
        elif self.stalls >= 2 or self.last_action == 'restore':
            goal = ('Change the hypothesis, not the same scalar. Test a local coordinate frame, '
                    'phase offset, event boundary or separate camera from object motion. '
                    'If motion is uncertain, correct the largest visible appearance error instead.')
            stage = 'rethink'
        elif key in b.checked and b.checked[key]['suggestions']:
            goal = 'Test one supported local AST edit if its clock belongs to the measured feature.'
            stage = 'rate'
        elif turn <= 5 or turn == 10:
            goal = ('Resolve the largest mismatch in motion direction, units or phase. '
                    'Fix major placement before retiming an unmatched object.')
            stage = 'motion'
        else:
            goal = ('Correct one remaining regional motion or geometry error. Preserve working '
                    'motion. Improve silhouette, depth or shading if the timing already agrees.')
            stage = 'refine'

        # Compare two versions on a fresh pair, within the same 3-call limit.
        # Never demand an extra-large render after a previous timeout.
        if (b.best == key and self.limit == 4 and not supplement and turn-self.last_probe >= 3
                and (self.stalls or turn in (4, 7, 10, 13))):
            pair = b.new_pair()
            if pair:
                return Step('challenge', (EDIT, WRITE, RENDER),
                            'Three calls in order. First ' + _render(pair) +
                            ' Second make ONE change. ' + goal + ' Third ' +
                            _render(sorted(b.panel + pair)), tuple(pair))
        tools = (EDIT, WRITE, RENDER)
        goal += ' Make the change first. ' + _render(b.panel[:2*self.limit], self.limit)
        if supplement and self.limit == 4 and turn < 14:
            tools += (VIEW,)
            goal += ' Also supplement the initial coverage. ' + _survey(supplement[:1])
        return Step(stage, tools, goal)

    def record(self, call, reply):
        if reply['call_id'] != call['call_id']:
            raise RuntimeError("Tool results out of order")
        name, out = call['name'], reply['output']
        message = out[0].get('text', '') if out else ''
        rec = dict(name=name, status='ok')
        if message.startswith('Tool error:'):
            rec['status'] = ('skipped' if message.startswith('Tool error: Skipped') else
                             'rejected' if message.startswith('Tool error: Batch rejected') else 'error')
            if rec['status'] == 'error' and name in (RENDER, SUBMIT):
                if 'timed out' in message:
                    self.stats['timeouts'] += 1
                    self.failed = 'timeout'
                    self.limit = max(1, self.limit//2)
                elif 'compilation' in message.lower() or 'still empty' in message:
                    self.failed = 'compile'
                else:
                    self.failed = 'arguments'
            return rec
        args = json.loads(call['arguments'])
        if name in (WRITE, EDIT):
            old_key = self.key
            if name == WRITE:
                self.source = args['source']
            else:
                old = args['old_text']
                # The upstream editor reads Python text in universal-newline mode.
                code = self.source.replace('\r\n', '\n').replace('\r', '\n')
                if not old or code.count(old) != 1:
                    raise RuntimeError("Editor mirror mismatch")
                self.source = code.replace(old, args['new_text'], 1)
            rec['changed'] = old_key != self.key
            rec['new_version'] = rec['changed'] and self.key not in self.sources and not self.empty()
            self.stats['unchanged_writes'] += int(not rec['changed'])
            if rec['changed']:
                self.failed = None
                self.misses = 0
            self.sources[self.key] = self.source
        elif name in (VIEW, RENDER):
            view = 'reference' if name == VIEW else args['view']
            if name == RENDER:
                self.stats['rendered_frames'] += len(args['frame_ids'])
                self.failed = None
            if view != 'candidate':
                rec['accepted_images'] = self.board.observe(self.key, args, out, view)
            rec['ids'] = args['frame_ids']
            rec['view'] = view
        elif name == SUBMIT and self.s.submitted and message == 'Submission sealed.':
            self.stats['submitted_sha256'] = self.key
            self.stats['submitted_incumbent'] = self.key == self.board.best
        rec['source_sha256'] = self.key
        return rec

    def advance(self, turn, step, calls, replies):
        before, b = self.key, self.board
        missing_before = b.missing(before)
        events, checks = [], []
        new, tried = set(), set()
        for call, reply in zip(calls, replies, strict=True):
            event = self.record(call, reply)
            events.append(event)
            if event.get('new_version'):
                new.add(self.key)
            if event.get('accepted_images') and event['name'] == RENDER:
                tried.add(self.key)
                if turn > self.prefix and not self.empty():
                    result = b.check(turn, self.source)
                    if result:
                        checks.append(result)
        if self.hybrid and turn == 8:
            self.stats['handover'] = dict(source_sha256=self.key, has_draft=not self.empty(),
                                          reference_ids=sorted(b.references))
            if not self.empty():
                rec = b.check(turn, self.source)
                if rec:
                    checks.append(rec)
        changed = self.key != before
        if changed:
            self.idle = 0
        if step.stage == 'restore':
            self.stats['restores'].append(dict(turn=turn, matched=self.key == b.best))
            if self.key == b.best:
                self.stalls = self.regressions = 0
        if step.pair:
            self.last_probe = turn
        if turn > self.prefix and step.stage not in ('submit','survey','final_check'):
            if step.stage in ('verify', 'handover'):
                # Partial progress is useful when rendering is slow. Do not
                # force a rewrite while evidence is still arriving.
                self.misses = self.misses + 1 if b.missing(self.key) == missing_before else 0
            elif step.stage != 'restore' and not changed:
                self.idle += 1
                self.stats['idle_revision_turns'] += 1
        # check() emits exactly one decision per source digest, possibly several
        # turns after the write. A stalled tool turn is not a rejected draft.
        for result in checks:
            if result['decision'] != 'kept_previous':
                self.stalls = self.regressions = 0
                continue
            self.stalls += 1
            self.stats['stalled_turns'] += 1
            # Match the audit definition. A tie or an incomplete paired test
            # still keeps the incumbent but cannot establish a regression.
            worse = {'rgb_mae', 'delta_mae', 'ssim', 'fresh pair delta_mae'}
            self.regressions = self.regressions + 1 if worse.intersection(result.get('reasons', ())) else 0
        self.last_action = step.stage
        self.stats['same_turn_tested'] += int(bool(new & tried))
        self.stats['distinct_changes'] += len(new)
        self.stats['pixel_changes'] += sum(int(r.get('different_pixels',False)) for r in checks)
        self.stats['promotions'] += sum(int(r['decision']=='improved') for r in checks)
        self.stats['reference_ids'] = sorted(b.references)
        self.stats['turns'].append(dict(turn=turn, stage=step.stage, goal=step.goal, offered=list(step.tools),
                                        actions=events, changed=changed, new_tested=bool(new & tried),
                                        source_sha256=self.key, suggested_pair=list(step.pair),
                                        render_batch_size=self.limit, stalls=self.stalls,
                                        regressions=self.regressions, idle=self.idle))
        if turn >= self.prefix and turn < 15 and not self.empty():
            note = b.describe(self.key)
            if self.stalls:
                note += f' {self.stalls} verified revisions without improvement. Avoid cosmetic rewrites.'
            if self.failed == 'timeout':
                note += f' Timed out. Use at most {self.limit} frames per render next.'
            elif self.failed == 'arguments':
                note += ' Check the allowed argument names, frame IDs and side_by_side view.'
            if not self.hybrid or turn != 8:
                if not changed and not checks and step.stage not in ('verify','restore','handover'):
                    note += ' No new tested draft. Include a meaningful edit before the next render.'
            self.history.append(dict(role='user', content=note))

    def run(self):
        while not self.s.done:
            turn = self.s.turn+1
            step = self.plan(turn)
            self.board.begin_turn(list(step.pair))
            if step.stage == 'restore':
                restore = 'Verified candidate to restore:\n' + self.sources[self.board.best]
                last = self.history[-1]
                if last.get('role') == 'user' and isinstance(last.get('content'), str):
                    self.history[-1] = dict(last, content=last['content'] + '\n\n' + restore)
                else:
                    self.history.append(dict(role='user', content=restore))
            prefix = step.stage == 'baseline'
            prompt = self.base if prefix else self.base+'\n'+GUIDE
            prompt += f'\nTurn {turn} of {self.s.max_calls}.'
            if step.goal:
                prompt += ' ' + step.goal
            items, calls = self.s.ask(self.history, prompt, tools=list(step.tools))
            if calls is None:
                break
            self.history.extend(items)
            results = self.s.call_tools(calls)
            self.history.extend(results)
            self.advance(turn, step, calls, results)
            if self.hybrid and turn == 8 and self.empty():
                self.stats['failure'] = 'no_draft_at_handover'
                break
            if not prefix:
                _shrink_history(self.history)
        if not self.s.submitted:
            self.stats['unsubmitted'] = True


def run_motion(session, hybrid):
    start = time.monotonic()
    control = MotionBatch(session, hybrid)
    try:
        control.run()
    finally:
        control.stats['elapsed_seconds'] = round(time.monotonic()-start, 3)
