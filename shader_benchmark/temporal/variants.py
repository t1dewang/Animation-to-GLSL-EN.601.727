"""Conservative single-literal edits to recognizable time arithmetic."""

import re
from dataclasses import dataclass


TOKEN = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/|^[ \t]*\#[^\n]*|"
                   r"[A-Za-z_]\w*|(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?|"
                   r"\+\+|--|[+*/-]=|==|!=|<=|>=|[^\s]", re.M)
FLOAT = re.compile(r"(?:\d+\.\d*|\.\d+)(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+")


@dataclass(frozen=True)
class Variant:
    source: str
    edit: str
