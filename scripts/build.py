# AstralFlow UI - Standalone build generator

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DIST = ROOT / "dist"
OUTPUT = DIST / "AstralFlow.lua"
LICENSES = ROOT / "licenses"

REQUIRE_PATTERN = re.compile(
    r"require\s*\(\s*(script(?:\.\w+)+)\s*\)"
)


def module_name(path):
    relative = path.relative_to(SRC)

    if relative.name == "init.lua":
        return "/".join(relative.parts[:-1]) or "init"

    return relative.with_suffix("").as_posix()


modules = {
    module_name(path): path
    for path in sorted(SRC.rglob("*.lua"))
    if path.read_text(encoding="utf-8-sig").strip()
}


def resolve_require(current, expression):
    parts = current.split("/")

    if current == "init":
        parts = []

    for part in expression.split(".")[1:]:
        if part == "Parent":
            if not parts:
                raise ValueError(
                    f"Invalid parent path in {current}"
                )

            parts.pop()
        else:
            parts.append(part)

    target = "/".join(parts) or "init"

    if target not in modules:
        raise ValueError(
            f"Missing module: {target} (from {current})"
        )

    return target


def transform(name, source):
    source = re.sub(
        r"(?m)^\s*--!strict\s*$",
        "",
        source
    )

    def replace(match):
        target = resolve_require(
            name,
            match.group(1)
        )

        return f'__require("{target}")'

    return REQUIRE_PATTERN.sub(replace, source)


if "init" not in modules:
    raise RuntimeError("src/init.lua is missing or empty")


output = [
    "--!nocheck",
    "-- AstralFlow UI",
    "-- Automatically generated. Do not edit.",
    "-- Licensed under GPL-3.0",
    "",
    "local __modules = {}",
    "local __cache = {}",
    "local __loading = {}",
    "",
    "local function __require(name)",
    "    if __cache[name] ~= nil then",
    "        return __cache[name]",
    "    end",
    "",
    "    assert(not __loading[name],",
    '        "Circular dependency: " .. name)',
    "",
    "    local loader = __modules[name]",
    "    assert(loader,",
    '        "Missing module: " .. name)',
    "",
    "    __loading[name] = true",
    "    local result = loader()",
    "    __loading[name] = nil",
    "",
    "    assert(result ~= nil,",
    '        "Module returned nil: " .. name)',
    "",
    "    __cache[name] = result",
    "    return result",
    "end",
    "",
]


# Include third-party license notices.

lucide_license = LICENSES / "Lucide.md"

if not lucide_license.is_file():
    raise RuntimeError(
        "Missing third-party license: licenses/Lucide.md"
    )

license_text = lucide_license.read_text(
    encoding="utf-8-sig"
)

license_header = [
    "-- Third-party license notices",
    "-- Source: https://github.com/latte-soft/lucide-roblox",
    "--",
]

for line in license_text.splitlines():
    license_header.append("-- " + line)

license_header.append("")

output[4:4] = license_header


for name, path in modules.items():
    source = path.read_text(encoding="utf-8-sig")
    source = transform(name, source)

    output.append(f"-- Module: {name}")
    output.append(f'__modules["{name}"] = function()')

    for line in source.splitlines():
        output.append("    " + line)

    output.append("end")
    output.append("")

    print(f"[AstralFlow] Bundled: {name}")

output.append('return __require("init")')

DIST.mkdir(parents=True, exist_ok=True)

OUTPUT.write_text(
    "\n".join(output) + "\n",
    encoding="utf-8"
)

print(f"[AstralFlow] Bundled {len(modules)} modules")
print(f"[AstralFlow] Output: {OUTPUT}")
print(f"[AstralFlow] Size: {OUTPUT.stat().st_size} bytes")
