#!/usr/bin/env python3
"""Fails when the code or the string catalog breaks the localization rules.

1. No Korean (Hangul) in string literals under app/**/*.swift: UI text is an English key, Korean lives in the
   catalog. Comments are ignored. Interpolated literals count ("\\(n)일" is a literal too).
2. Every key in app/TokenCats/Resources/Localizable.xcstrings has a translation in the required languages.
   Keys Xcode discovered on its own without one are reported here. The other languages in l10n/ may lag behind:
   a key they have not translated shows in English, and their missing keys are listed without failing.
3. Every translation takes the same arguments as its key: the same format specifiers (%@, %lld, %.1f) for the
   same arguments. A translation may reorder them with positions (%2$@ … %1$lld).

Usage: python3 scripts/check-strings.py   (exit code 1 on any finding)
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES = ROOT / "app"
CATALOG = ROOT / "app/TokenCats/Resources/Localizable.xcstrings"
SOURCE = "en"
REQUIRED = ["ko"]
OPTIONAL = sorted(folder.name for folder in (ROOT / "l10n").iterdir()
                  if folder.is_dir() and folder.name not in [SOURCE, *REQUIRED])
SPECIFIER = re.compile(r'%(?:(\d+)\$)?(@|lld|\.\d+f)')
HANGUL = re.compile(r'"(?:[^"\\\n]|\\.)*[가-힣](?:[^"\\\n]|\\.)*"')


def strip_comments(text):
    # Line comments only; the code base has no block comments with strings worth checking.
    return "\n".join(re.sub(r'(^|\s)//.*$', r'\1', line) for line in text.split("\n"))


def hangul_literals():
    findings = []
    for path in sorted(SOURCES.rglob("*.swift")):
        for number, line in enumerate(strip_comments(path.read_text()).split("\n"), 1):
            for match in HANGUL.finditer(line):
                findings.append(f"{path.relative_to(ROOT)}:{number}: {match.group(0)}")
    return findings


def missing_translations(languages):
    catalog = json.loads(CATALOG.read_text())
    findings = []
    for key, entry in catalog["strings"].items():
        localizations = entry.get("localizations", {})
        for language in languages:
            unit = localizations.get(language)
            if unit is None:
                findings.append(f"'{key}' has no {language} translation")
            elif "stringUnit" in unit and unit["stringUnit"].get("state") != "translated":
                findings.append(f"'{key}' {language} is {unit['stringUnit'].get('state')}")
    return findings


def arguments(text):
    """Argument position → conversion; a specifier without a position takes the next one."""
    found = {}
    for index, (position, conversion) in enumerate(SPECIFIER.findall(text), 1):
        found[int(position) if position else index] = conversion
    return found


def texts(localization):
    if "stringUnit" in localization:
        return [localization["stringUnit"]["value"]]
    return [unit["stringUnit"]["value"] for unit in localization["variations"]["plural"].values()]


def mismatched_arguments():
    catalog = json.loads(CATALOG.read_text())
    findings = []
    for key, entry in catalog["strings"].items():
        for language, localization in entry.get("localizations", {}).items():
            for text in texts(localization):
                if arguments(text) != arguments(key):
                    findings.append(f"'{key}' {language} takes other arguments: '{text}'")
    return findings


def main():
    findings = hangul_literals() + missing_translations(REQUIRED) + mismatched_arguments()
    for finding in findings:
        print(finding)
    untranslated = missing_translations(OPTIONAL)
    if untranslated:
        print(f"shown in English until translated ({len(untranslated)}):")
        for line in untranslated:
            print(f"  {line}")
    print(f"{len(findings)} finding(s)" if findings else "strings ok")
    sys.exit(1 if findings else 0)


if __name__ == "__main__":
    main()
