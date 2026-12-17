# TaskMate Mobile

Flutter companion app for the existing TaskMate PHP/MySQL application. It calls the versioned `/api/v1` API; the mobile app never connects directly to MySQL.

## Features

- Username/email login, registration, session restore, sign out, and secure local token storage.
- Dashboard stats, progress, upcoming deadlines, and recent activity.
- Searchable/filterable/paginated task list; create, edit, complete, and delete tasks.
- Category create, edit, and delete.
- Month/week deadline calendar, date selection, and create task on a selected date.
- Paginated activity history.
- Profile update and password change.

## Run on a device

1. Start Apache and MySQL. The default API URL for a physical device on the LAN is `http://192.168.43.243/TaskMate/api/v1`.
2. From this directory run:

   ```sh
   flutter pub get
   flutter run
   ```

3. Keep the phone and computer on the same trusted network. Apache must serve this project under `/TaskMate`, listen on the host's LAN interface, and be allowed through the Windows firewall for inbound HTTP (typically TCP port 80) on the **Private** network profile. Do not expose the development server to the public internet.

For an Android emulator, override the LAN URL with its host-machine alias:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2/TaskMate/api/v1
```

For iOS simulator use `--dart-define=API_BASE_URL=http://localhost/TaskMate/api/v1`. Override `API_BASE_URL` with the server's HTTPS address for deployed environments.

The Android manifest permits cleartext HTTP for local XAMPP development. Do not ship a production build with an HTTP API URL; configure HTTPS and use that HTTPS URL for `API_BASE_URL`.

## API/authentication notes

Base URL: `http://<host>/TaskMate/api/v1`. Authenticated requests attach `Authorization: Bearer <token>` and expect the API's `{success, data, message, error, meta}` envelope. API session tokens are kept with `flutter_secure_storage`; server-side sessions expire after seven days. The app returns to sign-in if the API reports an expired/invalid token.

See the project-level [API documentation](../README.md#flutter-api) for endpoint payloads and status codes.
