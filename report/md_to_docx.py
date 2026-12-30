"""Перенос аналитического раздела (Markdown + LaTeX) в документ Word.

Строчные формулы набираются обычным текстом с индексами, выносные формулы
заменяются пометками [MathType: <TeX>]: MathType принимает вставку TeX.
"""
import re

from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_COLOR_INDEX, WD_TAB_ALIGNMENT
from docx.shared import Cm, Pt

SYMBOLS = {
    "lambda": "λ", "Lambda": "Λ", "vartheta": "ϑ", "varphi": "φ", "psi": "ψ",
    "Psi": "Ψ", "mu": "μ", "alpha": "α", "partial": "∂", "le": "≤", "ne": "≠",
    "equiv": "≡", "ldots": "…", "cdot": "·", "circ": "°", "sin": "sin ",
    "cos": "cos ", "max": "max ", "arg": "arg ", "min": "min ", "sum": "Σ",
}
WRAPPERS = ("mathbf", "boldsymbol", "mathrm", "mathcal", "text")


def _group(tex, i):
    """Аргумент команды или индекса, начинающийся с позиции i."""
    if tex[i] == "{":
        depth, j = 0, i
        while True:
            depth += {"{": 1, "}": -1}.get(tex[j], 0)
            if depth == 0:
                return tex[i + 1:j], j + 1
            j += 1
    if tex[i] == "\\":
        m = re.match(r"\\[A-Za-z]+|\\.", tex[i:])
        return m.group(0), i + m.end()
    return tex[i], i + 1


def segments(tex, script=None):
    """Строчная формула TeX -> список (текст, 'sub' | 'sup' | None)."""
    out, i = [], 0
    while i < len(tex):
        c = tex[i]
        if c == "\\":
            m = re.match(r"\\([A-Za-z]+|.)", tex[i:])
            name, i = m.group(1), i + m.end()
            if name in WRAPPERS:
                arg, i = _group(tex, i)
                if name == "mathcal" and arg == "H":
                    out.append(("ℋ", script))
                else:
                    out += segments(arg, script)
            elif name == "dot":
                arg, i = _group(tex, i)
                inner = segments(arg, script)
                head = inner[0][0]
                inner[0] = (head[0] + "\u0307" + head[1:], inner[0][1])
                out += inner
            elif name in SYMBOLS:
                out.append((SYMBOLS[name], script))
            elif name in (";", ",", " "):
                out.append((" ", script))
            else:
                out.append((name, script))
        elif c in "_^":
            arg, i = _group(tex, i + 1)
            kind = "sub" if c == "_" else "sup"
            if arg == "\\circ":
                out.append(("°", script))
            else:
                out += segments(arg, kind)
        elif c in "{}":
            i += 1
        else:
            out.append(("−" if c == "-" else c, script))
            i += 1
    return out


def add_inline(par, text, bold=False, size=None):
    """Текст с $формулами$, **жирным** и `кодом` в абзац."""
    for part in re.split(r"(\$[^$]+\$|\*\*[^*]+\*\*|`[^`]+`)", text):
        if not part:
            continue
        if part.startswith("$"):
            for piece, script in segments(part[1:-1].replace("{,}", ",")):
                run = par.add_run(piece)
                run.bold = bold
                if script == "sub":
                    run.font.subscript = True
                elif script == "sup":
                    run.font.superscript = True
                if size:
                    run.font.size = Pt(size)
            continue
        if part.startswith("**"):
            add_inline(par, part[2:-2], True, size)
            continue
        code = part.startswith("`")
        run = par.add_run(part[1:-1] if code else part)
        run.bold = bold
        if code:
            run.font.name = "Courier New"
        if size:
            run.font.size = Pt(size)


def formula(doc, tex, number=None):
    """Пометка для MathType с номером формулы у правого края."""
    par = doc.add_paragraph()
    par.paragraph_format.first_line_indent = Cm(0)
    par.paragraph_format.line_spacing = 1.0
    par.paragraph_format.space_before = Pt(4)
    par.paragraph_format.space_after = Pt(4)
    par.alignment = WD_ALIGN_PARAGRAPH.LEFT
    par.paragraph_format.tab_stops.add_tab_stop(Cm(16.3), WD_TAB_ALIGNMENT.RIGHT)
    run = par.add_run(f"[MathType: {tex}]")
    run.font.size = Pt(11)
    run.font.highlight_color = WD_COLOR_INDEX.YELLOW
    if number is not None:
        par.add_run(f"\t({number})")


def table(doc, rows, widths=None, size=12):
    tbl = doc.add_table(rows=len(rows), cols=len(rows[0]))
    tbl.style = "Table Grid"
    for r, row in enumerate(rows):
        for c, value in enumerate(row):
            cell = tbl.cell(r, c)
            if widths:
                cell.width = Cm(widths[c])
            par = cell.paragraphs[0]
            par.paragraph_format.first_line_indent = Cm(0)
            par.paragraph_format.line_spacing = 1.0
            par.alignment = WD_ALIGN_PARAGRAPH.LEFT
            par.paragraph_format.keep_with_next = r < len(rows) - 1
            add_inline(par, value, bold=r == 0, size=size)
    doc.add_paragraph().paragraph_format.line_spacing = 1.0
    return tbl


def _display(doc, block):
    number = None
    m = re.search(r"\\qquad\s*\((\d+)\)\s*$", block)
    if m:
        number, block = int(m.group(1)), block[:m.start()]
    formula(doc, " ".join(block.split()), number)


def render(doc, markdown, heading_for):
    """Markdown -> docx. heading_for(уровень, текст) добавляет заголовок."""
    lines = markdown.replace("\r\n", "\n").split("\n")
    i = 0
    while i < len(lines):
        line = lines[i].strip()
        if not line or line.startswith(">"):
            i += 1
        elif line.startswith("#"):
            level = len(line) - len(line.lstrip("#"))
            heading_for(level, line[level:].strip())
            i += 1
        elif line.startswith("$$"):
            block = line[2:]
            while not block.endswith("$$"):
                i += 1
                block += " " + lines[i].strip()
            _display(doc, block[:-2])
            i += 1
        elif line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                row = lines[i].strip().strip("|")
                if not re.fullmatch(r"[-: |]+", row):
                    cells = re.findall(r"(?:\$[^$]*\$|[^|$])+", row)
                    rows.append([c.strip() for c in cells])
                i += 1
            table(doc, rows)
        else:
            par = doc.add_paragraph()
            add_inline(par, line)
            i += 1
