# P11k - Implementation plan: clean the Half-Life weapon assets out of the dev install

Authority: `description.txt` and `architecture-design.md`. hl only (no fork change, no tag).
**Human gate:** this task builds and tests the tool and runs `--list` only. Nobody runs `--apply` on `D:\Games` until the human has confirmed the exact list.

## 1. Changes (`features/p11k-clean-hl-dev-install`)
- `scripts/assets/hl_unused_assets.py` (scanner, list, apply, restore; standard library only);
- `scripts/assets/hl-asset-scope.txt` (candidate globs and keep lines, names only);
- `scripts/clean-hl-dev-install.bat` (`--list` default, `--apply`, `--restore <manifest>`; exit codes 0/1/5/8/9);
- `scripts/assets/tests/test_hl_unused_assets.py` (+ `__init__.py`);
- README section and two env vars (`TF_HL_QUARANTINE_DIR`, `TF_CLEAN_CONFIRM`).

## 2. Test cases
`unittest` against throw-away fake installs: scope parsing, candidates, code literal refs (`%d` patterns, ignored `%s` wildcards), BSP entity refs (prefixes, truncated lump), HUD lists, sentences, model events, import sources, classification (companions, events of kept models only, keep lines), read-only listing, confirm token, apply/restore (byte-identical, refuses a different file, quarantine inside the install, failure part-way), CLI refusal without or with a wrong token.
Evidence: E1 unit tests; E2 `--list` on `D:\Games` with an identical before/after file listing hash. E3 (refusal without the token) is covered by the unit test only: the real `--apply` was not run on `D:\Games`. E4-E8 wait for the human's confirmation.

## 3. Database / env
None. New env vars: `TF_HL_QUARANTINE_DIR`, `TF_CLEAN_CONFIRM` (README table).
