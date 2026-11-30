#!/usr/bin/env python3
"""Bundle Main.dc.html into one self-contained HTML file (scripts and images inlined).

Usage: python3 tools/build_single.py [output_path]   (default: dist/index.html)
"""
import base64, mimetypes, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist" / "index.html"

html = (ROOT / "Main.dc.html").read_text(encoding="utf-8")

# 1. Inline external local scripts.
def inline_script(m):
    src = m.group(1)
    code = (ROOT / src).read_text(encoding="utf-8")
    # Hide sequences that would make the HTML parser end or "double-escape" the
    # inline script (and swallow the rest of the page). \x3c is "<" in JS
    # strings, template literals and regexes alike. "<x-dc" is escaped too:
    # support.js re-reads the page source and takes the first "<x-dc" it sees.
    code = re.sub(r"<(?=!--|/?script|/?x-dc)", r"\\x3c", code, flags=re.I)
    return f"<script>/* {src} */\n{code}\n</script>"
html = re.sub(r'<script src="\./([^"]+)"></script>', inline_script, html)

# 2. Replace every ./assets/... and ./favicon.ico reference with a data URI.
missing = []
def data_uri(m):
    rel = m.group(1)
    p = ROOT / rel
    if not p.exists():
        missing.append(rel); return m.group(0)
    mime = mimetypes.guess_type(p.name)[0] or "application/octet-stream"
    if p.suffix == ".ico": mime = "image/x-icon"
    return f"data:{mime};base64," + base64.b64encode(p.read_bytes()).decode()
html = re.sub(r'\./((?:assets/[A-Za-z0-9._-]+)|favicon\.ico)', data_uri, html)

leftover = re.findall(r'(?:src|href)="\./[^"#]+"', html)
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(html, encoding="utf-8")
print(f"wrote {OUT} ({OUT.stat().st_size/1e6:.2f} MB)")
if missing: print("MISSING:", missing)
if leftover: print("UNRESOLVED local refs:", leftover)
