"""Optional adapter for candidate shaders using object-like numeric constants."""

import re

from .variants import TOKEN


DEFINE = re.compile(r"[ \t]*#[ \t]*define[ \t]+([A-Za-z_]\w*)[ \t]+"
                    r"((?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)[ \t]*(?://[^\n]*)?")


def inline_numeric_defines(source):
    """Inline single numeric literals; reject general preprocessing."""
    constants = {}
    pieces = []
    cursor = 0
    for token in TOKEN.finditer(source):
        value = token[0]
        if value.lstrip().startswith("#"):
            directive = DEFINE.fullmatch(value)
            if directive is None or directive[1] in constants:
                raise ValueError("Unsupported preprocessing directive.")
            pieces.append(source[cursor:token.start()])
            cursor = token.end()
            constants[directive[1]]=directive[2]
        elif value in constants:
            pieces.extend((source[cursor:token.start()],constants[value]))
            cursor=token.end()
    return "".join(pieces)+source[cursor:]


def expand_temporal_macros(source):
    """Expand bounded object/function defines with no includes or file I/O."""
    if len(source.encode()) > 32_768:
        raise ValueError("GLSL source exceeds the analysis length limit.")
    if not any(m[0].lstrip().startswith("#") for m in TOKEN.finditer(source)):
        return source

    from io import StringIO
    from pcpp import Preprocessor

    class DefinesOnly(Preprocessor):
        def __init__(self):
            super().__init__()
            self.line_directive = None
            self.expand_linemacro = self.expand_filemacro = self.expand_countermacro = False
            self.remaining = 100_000

        def on_directive_handle(self, directive, tokens, ifpassthru, precedingtoks):
            if directive.value != "define" or any(t.value in {"#", "##"} for t in tokens):
                raise ValueError("Only GLSL macro definitions without file access or token concatenation are supported.")
            return True

        def on_file_open(self, is_system_include, includepath):
            raise ValueError("GLSL macros cannot open files.")

        def on_error(self, file, line, msg):
            raise ValueError(f"GLSL macro expansion failed on line {line}.")

        def expand_macros(self, tokens, expanding_from=None):
            self.remaining -= len(tokens)
            if self.remaining < 0:
                raise ValueError("GLSL macro expansion exceeded its work limit.")
            return super().expand_macros(tokens, [] if expanding_from is None else expanding_from)

    cpp = DefinesOnly()
    try:
        cpp.parse(source)
        output = StringIO()
        cpp.write(output)
    except RecursionError as exc:
        raise ValueError("GLSL macros exceeded the nesting depth limit.") from exc
    expanded = output.getvalue()
    if len(expanded.encode()) > 32_768 or any(m[0].lstrip().startswith("#") for m in TOKEN.finditer(expanded)):
        raise ValueError("GLSL macro expansion failed to produce a single source file within the size limit.")
    return expanded
