"""Scoped may-depend analysis for candidate-only, single-pass GLSL.

Tree-sitter supplies syntax and source spans. The analysis tracks component
taint, follows acyclic function calls, and joins branch/loop states.
"""

from collections import defaultdict
from dataclasses import dataclass
from functools import lru_cache
import warnings

from tree_sitter import Language, Parser
import tree_sitter_glsl


CLOCKS = {"iTime", "iFrame"}
VECTORS = {prefix + str(n): n for prefix in ("vec", "ivec", "uvec", "bvec", "dvec")
           for n in (2, 3, 4)}
SWIZZLE = {c: i for series in ("xyzw", "rgba", "stpq") for i, c in enumerate(series)}
LOOPS = {"for_statement", "while_statement", "do_statement"}
COMPONENTWISE = {"abs","sign","floor","trunc","round","ceil","fract","mod","min","max","clamp",
                 "mix","step","smoothstep","radians","degrees","sin","cos","tan","asin","acos","atan",
                 "pow","exp","log","exp2","log2","sqrt","inversesqrt"}


@lru_cache(maxsize=1)
def language():
    with warnings.catch_warnings():
        warnings.filterwarnings("ignore", message="int argument support is deprecated", category=DeprecationWarning)
        return Language(tree_sitter_glsl.language())


def parse(source):
    return Parser(language()).parse(source.encode()).root_node


def field(node, name):
    return node.child_by_field_name(name)


def word(node):
    return node.text.decode() if node is not None else ""


def children(node):
    return [c for c in node.named_children if c.type != "comment"]


def span(node):
    return node.start_byte, node.end_byte


def sized(value, n):
    if len(value) == n:
        return value
    return (any(value),) * n


def union(*values):
    n = max(map(len, values), default=1)
    return tuple(any(x) for x in zip(*(sized(v, n) for v in values), strict=True)) if values else (False,)


def merge_states(left, right):
    for a, b in zip(left, right, strict=True):
        for name in a.keys() & b.keys():
            a[name] = union(a[name], b[name])


@dataclass
class Analysis:
    source: str
    observed: dict
    names: set
    functions: set
    unsupported: str | None = None

    def temporal(self, node):
        """True when all reachable evaluated contexts for this node are temporal."""
        return self.observed.get(span(node)) == {True}


class Flow:
    def __init__(self, root):
        self.definitions = defaultdict(list)
        self.observed = defaultdict(set)
        self.names = set()
        self.active = set()
        self.loop_control = []
        self.remaining = 100_000
        self.root = root

    def visit(self):
        self.remaining -= 1
        if self.remaining < 0:
            raise ValueError("Temporal analysis exceeded its static work limit.")

    def lookup(self, env, name):
        for scope in reversed(env):
            if name in scope:
                return scope[name]
        return (name in CLOCKS,)

    def record(self, node, value):
        self.observed[span(node)].add(any(value))
        return value

    def lvalue(self, node, env):
        if node.type == "identifier":
            name = word(node)
            return next((scope for scope in reversed(env) if name in scope), None), name, None
        if node.type in {"field_expression", "subscript_expression"}:
            scope, name, previous = self.lvalue(field(node, "argument"), env)
            if scope is None:
                return None, "", None
            if node.type == "field_expression":
                component = word(field(node, "field"))
                indices = tuple(SWIZZLE[c] for c in component) if component and all(c in SWIZZLE for c in component) else ()
            else:
                index = word(field(node, "index"))
                indices = (int(index),) if index.isdecimal() else ()
            slots = tuple(range(len(scope[name]))) if previous is None else previous
            if not indices or max(indices) >= len(slots):
                return scope, name, ()
            return scope, name, tuple(slots[i] for i in indices)
        return None, "", None

    def assign(self, node, value, env, guard=False):
        scope, name, indices = self.lvalue(node, env)
        if scope is None:
            return
        new = union(value, (guard,))
        if indices is None:
            scope[name] = sized(new, len(scope[name]))
        elif indices:
            slots = list(scope[name])
            for i, bit in zip(indices, sized(new, len(indices)), strict=True):
                slots[i] = bit
            scope[name] = tuple(slots)
        else:
            # Unknown index or aggregate member may affect any component.
            scope[name] = union(scope[name], (any(new),))
        if any(scope[name]):
            self.names.add(name)

    def expression(self, node, env, guard=False):
        if node is None:
            return (False,)
        self.visit()
        kind = node.type
        if kind == "identifier":
            value = self.lookup(env, word(node))
        elif kind in {"field_expression", "subscript_expression"}:
            base = self.expression(field(node, "argument"), env, guard)
            if kind == "field_expression":
                name = word(field(node, "field"))
                ixs = [SWIZZLE.get(c, len(base)) for c in name]
                value = tuple(base[i] for i in ixs) if ixs and max(ixs) < len(base) else (any(base),)
            else:
                index = field(node, "index")
                step = self.expression(index, env, guard)
                i = word(index)
                value = (base[int(i)],) if i.isdecimal() and int(i) < len(base) else (any(base) or any(step),)
        elif kind == "assignment_expression":
            lhs, rhs = field(node, "left"), field(node, "right")
            value = self.expression(rhs, env, guard)
            if word(field(node, "operator")) != "=":
                value = union(value, self.expression(lhs, env, guard))
            if lhs.type == "subscript_expression":
                value = union(value, self.expression(field(lhs, "index"), env, guard))
            self.assign(lhs, value, env, guard)
        elif kind == "update_expression":
            lhs = field(node, "argument")
            value = self.expression(lhs, env, guard)
            self.assign(lhs, value, env, guard)
        elif kind == "binary_expression":
            left=self.expression(field(node,"left"),env,guard)
            right=self.expression(field(node,"right"),env,guard)
            value=union(left,right)
            # Matrix/vector multiplication can depend on every input lane.
            if word(field(node,"operator"))=="*" and len(value)>1:
                value=(any(value),)*len(value)
        elif kind == "call_expression":
            args = children(field(node, "arguments"))
            values = [self.expression(arg, env, guard) for arg in args]
            name = word(field(node, "function"))
            choices = [entry for entry in self.definitions.get(name, ()) if len(entry[1]) == len(args)]
            if len(choices) == 1 and name not in self.active:
                value = self.call(choices[0], args, values, env, guard)
            elif name in VECTORS:
                parts = tuple(bit for v in values for bit in v)
                value = sized(parts, VECTORS[name])
            elif name in {"dot", "length", "distance", "determinant", "any", "all", "float", "int", "bool", "uint"}:
                value = (any(any(v) for v in values),)
            elif name in COMPONENTWISE and not choices:
                value = union(*values)
            else:
                # Built-in or unresolved overloaded call. Its return may
                # depend on every supplied operand; never infer its body.
                value = union(*values)
                value = (any(value),) * len(value)
        elif kind == "conditional_expression":
            cond = any(self.expression(field(node, "condition"), env, guard))
            alt = [scope.copy() for scope in env]
            left = self.expression(field(node, "consequence"), env, cond or guard)
            right = self.expression(field(node, "alternative"), alt, cond or guard)
            merge_states(env, alt)
            value = union(left, right, (cond,))
        else:
            value = union(*(self.expression(x, env, guard) for x in children(node)))
        return self.record(node, value)

    def declaration(self, node, env, guard):
        n = VECTORS.get(word(field(node, "type")), 1)
        for entry in node.children_by_field_name("declarator"):
            target, rhs = (field(entry, "declarator"), field(entry, "value")) if entry.type == "init_declarator" else (entry, None)
            while target is not None and target.type == "array_declarator":
                target = field(target, "declarator")
            if target is None or target.type != "identifier":
                continue
            # Initializer lookup sees the enclosing declaration if shadowed.
            value = self.expression(rhs, env, guard)
            name = word(target)
            env[-1][name] = sized(union(value, (guard,)), n)
            if any(env[-1][name]):
                self.names.add(name)

    def loop(self, node, env, guard, returned):
        env.append({})
        init = field(node, "initializer")
        if init is not None:
            self.statement(init, env, guard, returned)
        self.loop_control.append(False)
        while True:
            before = [scope.copy() for scope in env]
            condition = any(self.expression(field(node, "condition"), env, guard))
            active = guard or condition or self.loop_control[-1]
            self.statement(field(node, "body"), env, active, returned)
            self.expression(field(node, "update"), env, active)
            # Monotonic header join includes zero or more iterations.
            merge_states(env, before)
            if env == before and active == (active or self.loop_control[-1]):
                break
        self.loop_control.pop()
        env.pop()

    def statement(self, node, env, guard, returned):
        if node is None:
            return
        self.visit()
        kind = node.type
        if kind == "declaration":
            self.declaration(node, env, guard)
        elif kind == "compound_statement":
            env.append({})
            for x in children(node):
                self.statement(x, env, guard, returned)
            env.pop()
        elif kind == "if_statement":
            active = any(self.expression(field(node, "condition"), env, guard)) or guard
            alt = [scope.copy() for scope in env]
            for name, branch in (("consequence", env), ("alternative", alt)):
                branch.append({})
                self.statement(field(node, name), branch, active, returned)
                branch.pop()
            merge_states(env, alt)
        elif kind == "switch_statement":
            active = any(self.expression(field(node, "condition"), env, guard)) or guard
            previous = [scope.copy() for scope in env]
            for case in children(field(node,"body")):
                branch = [scope.copy() for scope in env]
                merge_states(branch, previous)
                branch.append({})
                self.statement(case, branch, active, returned)
                branch.pop()
                merge_states(env, branch)
                previous = branch
        elif kind in LOOPS:
            self.loop(node, env, guard, returned)
        elif kind in {"break_statement", "continue_statement"}:
            if self.loop_control and guard:
                self.loop_control[-1] = True
        elif kind == "return_statement":
            returned.append(union((guard,), *(self.expression(x, env, guard) for x in children(node))))
        elif kind in {"else_clause", "case_statement"}:
            for x in children(node):
                self.statement(x, env, guard, returned)
        else:
            self.expression(node, env, guard)

    def call(self, definition, args, values, outer, guard=False):
        fn, params, body = definition
        local = {name: sized(value, width) if mode != "out" else (False,) * width
                 for (name, width, mode), value in zip(params, values, strict=True)}
        self.names.update(name for name, value in local.items() if any(value))
        env = [outer[0].copy(), local]
        self.active.add(fn)
        returned = []
        try:
            self.statement(body, env, guard, returned)
        finally:
            self.active.remove(fn)
        outer[0].update(env[0])
        for arg, (name, _, mode) in zip(args, params):
            if mode in {"out", "inout"}:
                self.assign(arg, local[name], outer, guard)
        return union(*returned)

    def run(self):
        global_state = [{}]
        for node in children(self.root):
            if node.type == "function_definition":
                decl = field(node, "declarator")
                name = word(field(decl, "declarator"))
                params = []
                for p in children(field(decl, "parameters")):
                    label = word(field(p, "declarator"))
                    if label:
                        mode = next((c.type for c in p.children if c.type in {"out", "inout"}), "in")
                        params.append((label, VECTORS.get(word(field(p, "type")), 1), mode))
                self.definitions[name].append((name, params, field(node, "body")))
            elif node.type == "declaration":
                self.declaration(node, global_state, False)
        for fn in self.definitions.get("mainImage", ()):
            self.call(fn, (), [(False,)] * len(fn[1]), global_state)


def nodes(root):
    yield root
    for child in children(root):
        yield from nodes(child)


def analyze(source):
    from .source import expand_temporal_macros

    try:
        expanded = expand_temporal_macros(source)
        root = parse(expanded)
        if root.has_error:
            raise ValueError("The GLSL syntax tree contains a parse error.")
        flow = Flow(root)
        flow.run()
    except (ValueError, RecursionError) as exc:
        return Analysis(source, {}, set(), set(), str(exc))
    return Analysis(expanded, dict(flow.observed), flow.names, set(flow.definitions))
