#!/usr/bin/env python3
"""Generate the Dagger code of the template homerun2-service.

Dagger 1.0 needs the generated code in the repository. It depends on the
functions in main.go, and those differ between a pitcher and a catcher. So this
renders the module for both, runs `dagger generate` and merges the results:
lines that only one of them has get an `if` of the template.

Run it after a change of templates/homerun2-service/skeleton/.dagger/ci/main.go,
dagger-module.toml or dagger.toml, and commit the result. Needs Dagger 1.0 or
later, git and python3-jinja2.
"""
import difflib
import pathlib
import shutil
import subprocess
import tempfile

import jinja2

SKELETON = pathlib.Path(__file__).parent.parent / "templates/homerun2-service/skeleton"
MODULE = pathlib.Path(".dagger/ci")
SOURCES = [MODULE / f for f in ("main.go", "dagger-module.toml", "go.mod", "go.sum", ".gitignore")]
SOURCES.append(pathlib.Path("dagger.toml"))
# Stand-ins for the values of the template, replaced again after the generation.
VALUES = {"fullName": "homerun2-zzname", "redisStream": "zzstream"}
TYPES = ("pitcher", "catcher")


def generate(service_type, work):
    """Render the module for one type, generate its code, return {path: text}."""
    env = jinja2.Environment(
        variable_start_string="${{", variable_end_string="}}", keep_trailing_newline=True
    )
    for path in SOURCES:
        target = work / path
        target.parent.mkdir(parents=True, exist_ok=True)
        text = (SKELETON / path).read_text()
        target.write_text(env.from_string(text).render(values={**VALUES, "serviceType": service_type}))
    subprocess.run(["git", "init", "-q"], cwd=work, check=True)
    subprocess.run(["dagger", "generate", "-y"], cwd=work, check=True)
    files = {}
    for path in sorted(work.rglob("*")):
        rel = path.relative_to(work)
        if path.is_file() and rel.parts[0] != ".git" and rel != MODULE / "main.go":
            files[rel] = path.read_text()
    return files


def merge(texts):
    """Merge the pitcher and the catcher version of a file."""
    pitcher, catcher = (t.splitlines(keepends=True) for t in texts)
    out = []
    for op, a, b, c, d in difflib.SequenceMatcher(None, pitcher, catcher, False).get_opcodes():
        if op == "equal":
            out += pitcher[a:b]
            continue
        for name, lines in zip(TYPES, (pitcher[a:b], catcher[c:d])):
            if lines:
                out += ['{% if values.serviceType == "' + name + '" %}', *lines, "{% endif %}"]
    return "".join(out)


def main():
    results = []
    for service_type in TYPES:
        with tempfile.TemporaryDirectory() as tmp:
            results.append(generate(service_type, pathlib.Path(tmp)))
    if results[0].keys() != results[1].keys():
        raise SystemExit("pitcher and catcher have different files, main() has to handle that")

    shutil.rmtree(SKELETON / MODULE / "internal", ignore_errors=True)
    for rel in results[0]:
        texts = [r[rel] for r in results]
        if any(mark in t for t in texts for mark in ("${{", "{%", "{#")):
            raise SystemExit(f"{rel}: the generated code has characters of the template language")
        text = merge(texts)
        for key, value in VALUES.items():
            text = text.replace(value, "${{ values." + key + " }}")
        target = SKELETON / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)


if __name__ == "__main__":
    main()
