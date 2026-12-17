"""Consulta e atualização manual do mapa parcial de métodos Objective-C."""
import json
import re
import subprocess
import sys
from pathlib import Path

index = Path(__file__).resolve().with_name("CODE_INDEX.json")
root = index.parent.parent
data = json.loads(index.read_text(encoding="utf-8"))
modules = data["modules"]
query = " ".join(sys.argv[1:]).casefold()
if query == "--refresh":
    def git(*args):
        return subprocess.check_output(["git", *args], cwd=root).decode().strip()

    sha = git("rev-parse", "HEAD")
    method = re.compile(r"^[-+] *\([^)]+\)\s*(\w+)")
    for module in modules:
        path = module["path"]
        if git("status", "--porcelain", "--", path):
            sys.exit("Alterações locais em " + path)
        lines = git("show", sha + ":" + path).splitlines()
        module["symbols"] = [[i, m.group(1)] for i, line in enumerate(lines, 1)
                             if "{" in line and (m := method.match(line))]
    data["code_sha"] = sha
    output = json.dumps(data, ensure_ascii=False, indent=2)
    output = re.sub(r'\[\s+(\d+),\s+("[^"]+")\s+\]', r'[\1, \2]', output)
    index.write_text(output + "\n", encoding="utf-8")
else:
    print(data["code_sha"])
    for module in modules:
        path = module["path"]
        if not query:
            print(path, module["topic"])
            continue
        for line, name in module["symbols"]:
            if query in (path + " " + module["topic"] + " " + name).casefold():
                print(f"{path}:{line} {name}")
