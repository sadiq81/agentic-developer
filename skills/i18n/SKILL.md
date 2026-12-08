---
name: i18n
description: Localisation conventions - source language, translation files, formatting of dates, numbers and plurals. Use when adding user-facing text.
---

# Localisation

- Source language: English. Translations: Danish.
- Strings go in String Catalogs (`Localizable.xcstrings`) on Apple platforms, JSON message files on the web, never concatenated in code.
- Add every new string's translations in the same commit.
- Dates, numbers and currency go through one formatting helper that uses the app's locale.
- Use the platform's plural rules, never `count == 1 ? … : …`.
- Leave room for longer text (Danish and German run longer than English).
- Pin the locale in tests, so formatting tests are stable.
