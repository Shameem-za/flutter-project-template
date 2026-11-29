# Working agreement

- Never change anything on your own judgement: models, APIs, flows, UI,
  shared widgets or existing behaviour. Do only what was asked.
- When something conflicts (the API vs the app, a rule vs the request, a
  backend inconsistency, a missing or ambiguous value), stop and report it:
  what the conflict is, where it shows (field, endpoint, file), and a
  suggested solution. Ask for permission before implementing any fix or
  workaround.
- Follow production-grade, real-world app norms. Fix a problem where it
  belongs: backend data issues (e.g. an endpoint returning display text
  instead of option keys) are raised for the backend to fix, not patched
  around in the app.

# Code quality rules

These apply to all work in this project. Write production-grade code and
make no mistakes: check your work so errors are caught before handing it
over, not after.

- Don't over-engineer or complicate the code. Pick the simplest efficient
  solution a real-world production app would use: no extra abstractions,
  layers, options, configurability or "just in case" handling the task
  doesn't need. Prefer existing widgets, utilities and patterns over new ones.
- Finish with `dart format` and a clean `flutter analyze lib`: no errors,
  warnings, infos or unused imports. Run `build_runner` whenever models or
  providers change.
- Before reporting done, re-read the full diff. Check for leftover debug code,
  wrong or duplicated values, broken `const` usage, and edits that went
  further than intended. Scripted or bulk edits must be reviewed line by line.
- Never state that something works unless it was verified. Say plainly what
  was checked (analysis, a device run) and what was not.
- Handle every state a screen can reach: loading, error with retry, empty or
  missing data, and long or localized text. Never force-unwrap (`!`) values
  that can be null at runtime.
- Match the existing architecture: feature folders with
  view/view_model/repo/model/widgets, Riverpod with codegen, freezed models,
  repositories behind an interface so mock data can be swapped for the API
  without touching widgets.
- No dead code or silent no-ops. An intentionally unfinished action gets a
  `TODO:` naming what it waits for, and is reported to the user.
- Keep widgets small and reusable, name things clearly, and add doc comments
  that explain why, not what.
- Don't touch release behaviour with debug-only shortcuts; guard them with
  `kDebugMode`.

# Network layer rules

- Call the API only through `apiProvider`: `api.public` for endpoints that
  need no session (login, OTP, refresh), `api.authed` for everything else.
  The authed client adds the bearer token and refreshes it on a 401 itself;
  never handle tokens or 401s in a repository.
- Keep every path in `lib/app/constants/endpoints.dart`, relative to the base
  URL from `AppEnvironment`.
- Read responses with `parseData` / `parsePaged` from
  `lib/app/services/api/api_response.dart`; don't unwrap the
  `{success, message, data, errors, meta}` envelope by hand.
- Repositories let the typed exceptions from `api_exceptions.dart` through.
  View models turn them into `Status.failure(errorMessageOf(error))`.
- The network layer never navigates or shows UI. A failed refresh clears the
  tokens and fires `AuthEvents`; `SessionController` and the router's
  redirect take the user to login.
- After sign-in, save the tokens with `tokenStorageProvider` and call
  `sessionControllerProvider.notifier.begin()`. Sign out with `end()`.
- Every key written to the device lives in `StorageKeys`.

# Responsive sizing rules

- Prevent overflow with flexible layout first: `Expanded`/`Flexible` for the
  element that should absorb spare space, a scroll view for forms, and
  `maxLines` + ellipsis or `FittedBox(fit: BoxFit.scaleDown)` for text that can
  grow (long labels, large system font sizes).
- Use `.dp` from `the_responsive_builder` for fixed heights, widths, gaps,
  padding, icon sizes and corner radii. It equals the plain value on screens
  375×667 and larger and shrinks slightly on smaller phones; it never enlarges.
- Keep font sizes as plain numbers. Flutter already applies the user's text
  scaling; do not use `.sp`, which would apply it a second time.
- Cap content width on tablets and landscape with `AppSizes.maxContentWidth`,
  centred, so cards, buttons and the bottom nav don't stretch edge to edge.
