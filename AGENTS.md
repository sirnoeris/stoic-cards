# Agent guide

## Build discipline

- Build only the approved scope. No extra features, refactors, or speculative abstractions.
- Before writing new code, stop at the first option that works:
  1. Code that already exists in this repo.
  2. The language's standard library.
  3. Platform built-ins (for example SwiftUI, WidgetKit, Foundation, or browser APIs).
  4. Only then, the smallest new code that works, with a test if it has logic.
- Add no new dependencies unless the approved spec names them.
- Never cut security, input validation, error or data-loss handling, accessibility, tests, or any feature that was asked for.
