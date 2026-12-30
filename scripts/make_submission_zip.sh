#!/usr/bin/env bash
# Собирает архив сдачи deliver/task_of_landing_on_the_Moon_var15.zip.
# Python вместо zip: он помечает кириллические имена файлов как UTF-8,
# и архив корректно открывается в Windows.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 - <<'EOF'
import sys
import zipfile
from pathlib import Path

NAME = "task_of_landing_on_the_Moon_var15"
files = [Path("deliver/README.md"), Path("report/draft-submission.docx")]
for folder in ("matlab", "results"):
    files += sorted(p for p in Path(folder).rglob("*") if p.is_file())

missing = [str(p) for p in files if not p.is_file()]
if missing:
    sys.exit("Нет файлов: " + ", ".join(missing))

out = Path("deliver") / f"{NAME}.zip"
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
    for path in files:
        inner = "README.md" if path.parts[0] == "deliver" else path.as_posix()
        archive.write(path, f"{NAME}/{inner}")
print(f"{out}: {len(files)} файлов, {out.stat().st_size} байт")
EOF
