# Contributing to `formio_flutter`

Thank you for your interest in contributing to **`formio_flutter`**, originally architected and maintained by **Naji Ezzeldien (`@najiezzeldien`)**.

## Core Engineering Standards

1. **One Public Declaration Per File**: Every file under `lib/src/` must expose at most one public `class`, `enum`, `typedef`, or `extension`.
2. **Effective Dart API Documentation**: Every public member must carry `///` Dartdoc comments without Javadoc tags (`@param`, `@return`), so `dart analyze --fatal-infos` passes with zero warnings.
3. **Zero Native/Third-Party Bloat**: Core features must remain pure Dart/Flutter across all 6 platforms (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`). Integrate external I/O exclusively through adapter interfaces (`FormioNetworkAdapter`, `FormioFileAdapter`).
4. **Financial & Numeral Precision**:
   * Never use `double` for monetary arithmetic; use `FormioDecimal`.
   * Format all numbers, dates, and counters using standard Western numerals (`0123456789`).
   * Maintain 100% localization parity across `FormioLocalizations` (`en` and `ar`) without inline locale ternaries.
5. **Memory Discipline**: Every `ChangeNotifier`, `ValueNotifier`, `TextEditingController`, `FocusNode`, and `ScrollController` owned by a widget or controller must be deterministically disposed.

## Pull Request Workflow

1. Fork `https://github.com/najiezzeldien/formio_flutter` and create a feature branch (`feat/your-feature` or `fix/issue-description`).
2. Add unit or widget tests under `test/` covering your change.
3. Verify locally before opening a Pull Request:
   ```sh
   dart format --output=none --set-exit-if-changed .
   flutter analyze --fatal-infos
   flutter test
   ```
4. Use Conventional Commits (`feat(components): ...`, `fix(validator): ...`, `docs(readme): ...`).

## Licensing & Attribution

By submitting a Contribution to this repository, you agree that your Contribution is licensed under the **Apache License, Version 2.0** (Section 5 of `LICENSE`), preserving the original copyright and `NOTICE` attribution of Naji Ezzeldien (`@najiezzeldien`).
