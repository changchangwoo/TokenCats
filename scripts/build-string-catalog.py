#!/usr/bin/env python3
"""Builds app/TokenCats/Resources/Localizable.xcstrings from the translation fragments in l10n/.

One folder per language, named by its language code; the folders are the list of languages:

    l10n/ko/store.json        { "Store": "상점", "%lld days": "%lld일" }
    l10n/zh-Hans/store.json   { "Store": "商店", "%lld days": "%lld 天" }
    l10n/en/store.json        { "%lld days|one": "%lld day" }

A fragment maps an English key (the literal in the code) to its text in the folder's language. A key a language
has not translated is left out of the catalog for that language, and the app shows the English key there; the
count of translated keys per language is printed. The file names inside a folder are free; a key may sit in
several files of one language as long as its text is the same.

"<key>|<category>" (zero, one, two, few, many) is a plural variant for a key that carries a %lld; the plain key
is the `other` form. `en` is the source language: its text is the key itself, so its folder holds only plural
variants.

Every key is marked `manual` so Xcode never prunes it; keys Xcode discovers on its own land without
translations, which scripts/check-strings.py reports.
"""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FRAGMENTS = ROOT / "l10n"
CATALOG = ROOT / "app/TokenCats/Resources/Localizable.xcstrings"
SOURCE = "en"
OTHER = "other"
CATEGORIES = {"zero", "one", "two", "few", "many"}


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def read_language(folder):
    """Key → {plural category → text} for one language folder; the plain key is `other`."""
    texts = {}
    for path in sorted(folder.glob("*.json")):
        where = f"{folder.name}/{path.name}"
        for key, value in json.loads(path.read_text()).items():
            base, _, form = key.partition("|")
            form = form or OTHER
            if form != OTHER and form not in CATEGORIES:
                sys.exit(f"{where}: unknown form '{form}' in '{key}'")
            if form != OTHER and "%lld" not in base:
                sys.exit(f"{where}: '{key}' given but the key has no %lld")
            if form == OTHER and folder.name == SOURCE:
                sys.exit(f"{where}: '{key}' is its own {SOURCE} text; only plural variants go here")
            forms = texts.setdefault(base, {})
            if forms.get(form, value) != value:
                sys.exit(f"{where}: '{key}' already translated as '{forms[form]}'")
            forms[form] = value
    return texts


def localization(forms):
    if set(forms) == {OTHER}:
        return unit(forms[OTHER])
    return {"variations": {"plural": {form: unit(value) for form, value in forms.items()}}}


def main():
    languages = {folder.name: read_language(folder) for folder in sorted(FRAGMENTS.iterdir()) if folder.is_dir()}
    source = languages.pop(SOURCE, {})
    if not languages:
        sys.exit(f"no language folders in {FRAGMENTS}")
    keys = sorted(set().union(*languages.values()))
    strings = {}
    for key in keys:
        localizations = {}
        for language, texts in languages.items():
            if key not in texts:
                continue
            if OTHER not in texts[key]:
                sys.exit(f"'{key}' has {language} plural variants but no plain text")
            localizations[language] = localization(texts[key])
        if key in source:
            localizations[SOURCE] = localization({OTHER: key, **source[key]})
        strings[key] = {"extractionState": "manual", "localizations": localizations}
    for key in source.keys() - set(keys):
        sys.exit(f"'{key}' has {SOURCE} plural variants but no translation")
    catalog = {"sourceLanguage": SOURCE, "strings": strings, "version": "1.0"}
    CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
    print(f"{len(strings)} keys → {CATALOG.relative_to(ROOT)}")
    for language, texts in languages.items():
        print(f"  {language}: {len(texts)}/{len(strings)}")


if __name__ == "__main__":
    main()
