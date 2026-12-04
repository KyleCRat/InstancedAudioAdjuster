# Instanced Audio Adjuster

## Lua checks

Use StyLua 2.5.2 and Selene 0.31.0 from the repository root. Both cover all
addon Lua. Review new WoW globals and Settings members before adding them to
`wow.yml`.

Apply formatting with `stylua --verify .`. Use four spaces, LF line endings,
and an 80-column guide. Group related declarations and separate multiline
blocks from neighboring statements with a blank line. Keep nonempty functions,
loops, and multi-branch conditionals multiline. A short single-branch
conditional can fit on one line.

Run the checks below with a Lua 5.1 compiler. Resolve all formatter and lint
findings, and verify that each file listed in the TOC exists.

```powershell
stylua --check .
selene .
luac -p InstancedAudioAdjuster.lua SoundPanel.lua
git diff --check
```

## Blizzard references

Use the `wow-blizzard-ref` skill with the local Retail exports for API and UI
lookups. Code lives in
`D:/World of Warcraft/_retail_/BlizzardInterfaceCode/Interface/AddOns/` and art
in `D:/World of Warcraft/_retail_/BlizzardInterfaceArt/Interface/`.

If the export is missing, stale, or of unknown build, ask in plain chat for a
refresh to the required build. Continue independent work and wait for the
refresh before drawing build-specific conclusions. Use remote UI-source
comparisons only when explicitly requested and identify both builds.
