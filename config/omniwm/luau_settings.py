"""Read OmniWM's generated literal tables without executing the user's Luau.

The monitor agent needs source offsets so it can patch only the relevant fields.
Reject expressions, mixed tables and duplicate keys rather than guessing.
"""

import json
import re


TOKEN = re.compile(r'--(?!\[)[^\n]*|\s+|"(?:[^"\\]|\\.)*"|[A-Za-z_]\w*|-?\d+(?:\.\d+)?(?:[Ee][+-]?\d+)?|.', re.S)


class Settings:
    def __init__(self, source):
        self.source = source
        self.spans = {}
        self.tokens = (m for m in TOKEN.finditer(source) if not m[0].isspace() and not m[0].startswith("--"))
        self.advance()
        for token in ("local", "settings", ":", "OmniWMSettings", "="):
            self.take(token)
        self.data = self.value(())
        self.take("return")
        self.take("settings")
        if self.token or not isinstance(self.data, dict):
            raise ValueError("expected one settings table")

    def advance(self):
        match = next(self.tokens, None)
        self.token = match[0] if match else ""
        self.start = match.start() if match else len(self.source)

    def take(self, expected=None):
        token = self.token
        if not token or (expected and token != expected):
            line = self.source.count("\n", 0, self.start) + 1
            raise ValueError(f"unsupported settings.luau at line {line}: expected {expected or 'value'}")
        self.end = self.start + len(token)
        self.advance()
        return token

    def value(self, path):
        start = self.start
        if self.token == "{":
            self.take()
            fields, rows = {}, []
            while self.token != "}":
                key = None
                if self.token == "[":
                    self.take()
                    key = json.loads(self.take())
                    self.take("]")
                    if not isinstance(key, str):
                        raise ValueError(f"expected a string key in {path}")
                elif self.token not in ("true", "false") and self.token.isidentifier():
                    key = self.take()
                if key is not None:
                    self.take("=")
                    if key in fields:
                        raise ValueError(f"duplicate key {key} in {path}")
                    fields[key] = self.value(path + (key,))
                else:
                    rows.append(self.value(path + (len(rows),)))
                if self.token != "}":
                    self.take(",")
            self.take("}")
            if fields and rows:
                raise ValueError(f"mixed table at {path}")
            value = fields or rows
        else:
            token = self.take()
            if token == "null":
                raise ValueError("null is not a Luau literal")
            value = json.loads(token)
        self.spans[path] = start, self.end
        return value
