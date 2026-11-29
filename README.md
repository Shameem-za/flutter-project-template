# flutter_template

Starter for new Flutter apps: the base layer extracted from mohabbath (which
grew out of matrimony). It has the network layer, session handling, router
auth gate and folder layout, and no app features.

## What's inside

```
lib/
├── main.dart                     # ProviderScope, MaterialApp.router, offline + session-expired handling
├── app/                          # App-wide plumbing, no screens
│   ├── config/app_environment.dart       # staging / production flavors and base URLs
│   ├── constants/
│   │   ├── endpoints.dart                # every API path, relative to the base URL
│   │   └── storage_keys.dart             # every key written to the device
│   ├── models/paged.dart                 # Paged<T> + PageMeta for list endpoints
│   ├── providers/theme_mode_provider.dart
│   ├── router/
│   │   ├── app_routes.dart               # route paths
│   │   └── app_router.dart               # GoRouter + auth-gate redirect
│   ├── services/
│   │   ├── api/
│   │   │   ├── api_service.dart          # apiProvider: public / authed Dio clients
│   │   │   ├── api_config.dart           # base URL, timeouts, refresh call shape
│   │   │   ├── api_response.dart         # parseData / parsePaged envelope readers
│   │   │   ├── token_storage.dart        # access + refresh tokens
│   │   │   ├── exceptions/api_exceptions.dart   # typed errors with user-safe messages
│   │   │   └── interceptors/
│   │   │       ├── auth_interceptor.dart     # adds Authorization: Bearer
│   │   │       ├── error_interceptor.dart    # maps errors; refreshes + replays on 401
│   │   │       └── logging_interceptor.dart  # debug-only request/response log
│   │   ├── auth/
│   │   │   ├── auth_events.dart          # "session expired" signal from the network layer
│   │   │   └── session_controller.dart   # signed in / out; the router redirects on it
│   │   ├── connectivity/                 # online/offline + full-screen offline page
│   │   └── local_storage/                # SharedPreferences wrapper
│   ├── theme/                            # AppColors, AppTheme, AppSizes
│   └── utils/status/status.dart          # Status: initial / loading / success / failure
└── src/
    ├── features/                 # One folder per feature
    │   ├── auth/view/login_screen.dart   # placeholder: replace with the real sign-in
    │   └── home/view/home_screen.dart    # placeholder: replace with the real home
    └── widgets/                  # Shared widgets: Alert, Loader, ErrorRetry, PrimaryButton
test/
├── api/token_refresh_test.dart   # refresh + replay, one refresh per burst, failed refresh, public client
├── auth/session_controller_test.dart
└── widget_test.dart              # router auth gate: login / home / sign out / expired session
```

### How a request flows

1. A repository calls `api.authed.get(Endpoints.x)` (or `api.public` for
   endpoints that need no session).
2. `AuthInterceptor` adds the bearer token, and `LoggingInterceptor` logs the
   call in debug builds.
3. On a 401, `ErrorInterceptor` refreshes the token once (concurrent 401s
   share it), then replays the request. If the refresh fails, it clears the
   tokens and fires `AuthEvents`. `SessionController` then flips to signed
   out, the router sends the user to login, and `main.dart` shows the message.
4. Any other failure becomes a typed exception (`NoInternetConnectionException`,
   `BadRequestException`…) whose `toString()` is safe to show.
5. The repository reads the body with `parseData` / `parsePaged`.

## Adding a feature

```
lib/src/features/orders/
├── model/order.dart                    # freezed + json_serializable
├── repo/orders_repository.dart         # interface + @riverpod provider + impl
├── view_model/orders_view_model.dart   # @riverpod notifier holding a Status
├── view/orders_screen.dart
└── widgets/                            # widgets only this feature uses
```

```dart
abstract class OrdersRepository {
  Future<Paged<Order>> fetch({int page = 1});
}

@riverpod
OrdersRepository ordersRepository(Ref ref) =>
    OrdersRepositoryImpl(api: ref.watch(apiProvider));

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl({required this.api});

  final Api api;

  @override
  Future<Paged<Order>> fetch({int page = 1}) async {
    final response = await api.authed.get<dynamic>(
      Endpoints.orders,
      queryParameters: {'page': page},
    );
    return parsePaged(response, Order.fromJson);
  }
}
```

In the view model, catch errors and store `Status.failure(errorMessageOf(error))`.
Add the route to `app_routes.dart` / `app_router.dart`, then run
`dart run build_runner build --delete-conflicting-outputs`.

## Running

```sh
flutter run                                   # staging (debug default)
flutter run --dart-define=APP_ENV=production
flutter run --dart-define-from-file=.env      # values from .env (copy .env.example)
```

VS Code has **staging** and **production** launch configs in `.vscode/launch.json`.

## Start a new project from this template

```sh
# 1. Create the app with its own org / bundle ID
flutter create --org com.yourcompany --platforms android,ios my_app
cd my_app

# 2. Copy the template in (replaces the counter app)
T=~/Work/Zartek/flutter_template
rm -rf lib test
cp -R "$T/lib" "$T/test" "$T/.vscode" .
cp "$T/analysis_options.yaml" "$T/.gitignore" "$T/.env.example" "$T/AGENTS.md" "$T/CLAUDE.md" .

# 3. Dependencies
flutter pub add 'flutter_riverpod:^2.6.1' 'riverpod_annotation:^2.6.1' 'dio:^5.8.0+1' \
  'go_router:^16.2.0' 'shared_preferences:^2.5.3' 'synchronized:^3.3.1' \
  'connectivity_plus:^7.0.0' 'the_responsive_builder:^1.0.6+4' \
  'loading_animation_widget:^1.3.0' 'freezed_annotation:^3.1.0' 'json_annotation:^4.9.0' \
  'dev:build_runner:^2.5.4' 'dev:freezed:^3.1.0' 'dev:json_serializable:^6.9.5' \
  'dev:riverpod_generator:^2.6.5'

# 4. Point the tests at the new package (lib/ uses relative imports, so only test/ changes)
sed -i '' 's#package:flutter_template/#package:my_app/#g' $(grep -rl 'package:flutter_template/' test)

# 5. Generate code and check
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Then set these for the project:

- [ ] App name: `title` in `lib/main.dart`
- [ ] API hosts: `apiBaseUrl` in `lib/app/config/app_environment.dart`
- [ ] Refresh path: `Endpoints.refresh`. If the backend's refresh body or
      response isn't `{refresh}` → `{access, refresh}`, pass
      `buildRefreshBody` / `parseRefreshResponse` to `ApiConfig` in
      `api_service.dart`.
- [ ] Brand colour: `AppColors.primary`
- [ ] Replace the placeholder login and home screens with real features
