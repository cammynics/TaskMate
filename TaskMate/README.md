# TaskMate

TaskMate is a PHP 8.1+ personal task organizer built with a small custom MVC structure, PDO, and the existing `taskmate_db` MySQL/MariaDB schema. It does not create tables, alter columns, or add migrations. The provided `.env` is configured for a local XAMPP install; update it for your own MySQL credentials before deployment.

## Database inspected

The schema is in [`taskmate_db.sql`](./taskmate_db.sql). All four tables use InnoDB:

| Table | Primary key | Columns and relationships |
|---|---|---|
| `users` | `user_id` | `fullname`, `username` (unique), `email` (unique), `password`, `created_at`, `updated_at`; parent of categories, tasks, and activity logs. |
| `categories` | `category_id` | `user_id`, `category_name`, `description`, `created_at`; unique (`user_id`, `category_name`); `user_id` references `users.user_id` with cascade delete. |
| `tasks` | `task_id` | `user_id`, nullable `category_id`, `title`, `description`, enum `priority` (`Low`, `Medium`, `High`), enum `status` (`Pending`, `In Progress`, `Completed`), nullable `due_date`, `created_at`, `updated_at`; `user_id` references users with cascade delete; category references categories with `ON DELETE SET NULL`. |
| `activity_logs` | `log_id` | `user_id`, nullable `task_id`, `activity_type`, `activity_description`, `activity_date`; user references users with cascade delete; task references tasks with `ON DELETE SET NULL`. |

`users.username` and `users.email` have unique indexes. Foreign keys are `fk_categories_user`, `fk_tasks_user`, `fk_tasks_category`, `fk_logs_user`, and `fk_logs_task`. There is no database constraint that guarantees a task's category belongs to the same user; TaskMate checks category ownership before assignment and joins categories through both the category and user IDs. No schema change is required.

## Project layout

| Path | Purpose |
|---|---|
| `index.php` | Front controller, session/security headers, service construction, and route dispatch. |
| `api/index.php` | Versioned JSON API bootstrap, bearer-session handling, and API error handling. |
| `api/ApiController.php` | API routing, validation, JSON response envelope, and endpoint actions. |
| `.env` | Local application/database settings. Keep private; `.htaccess` denies web access and `.gitignore` excludes it. |
| `.env.example` | Safe template for environment settings. |
| `.htaccess` | Disables directory indexes and blocks direct requests to application/configuration files. |
| `config/App.php` | Minimal `.env` loader and application environment helper. |
| `config/database.php` | PDO MySQL connection with exceptions and native prepared statements. |
| `core/Controller.php` | Shared rendering, authentication guard, POST/CSRF validation, and redirects. |
| `core/helpers.php` | HTML escaping, route URLs, CSRF, flash messages, and date validation helpers. |
| `app/Models/` | Prepared-statement data access for users, tasks, categories, and activity logs. |
| `app/Controllers/` | Login/registration, dashboard, tasks, categories, calendar, activity, profile, and logout logic. |
| `app/Views/` | Page templates and shared guest/application layouts. |
| `public/assets/css/app.css` | Responsive visual styles. |
| `public/assets/js/app.js` | Mobile navigation and confirmation prompts for destructive actions. |
| `taskmate_db.sql` | Existing database dump; import it only if the database has not already been set up. |

Controller files are `AuthController.php`, `DashboardController.php`, `TaskController.php`, `CategoryController.php`, `CalendarController.php`, `ActivityController.php`, and `ProfileController.php`, all under `app/Controllers/`. The matching database models are `User.php`, `Task.php`, `Category.php`, and `ActivityLog.php`, under `app/Models/`. Views are split into `auth/` (`login.php`, `register.php`), `dashboard/` (`index.php`), `tasks/` (`index.php`, `form.php`), `categories/` (`index.php`), `calendar/` (`index.php`), `activity/` (`index.php`), `profile/` (`index.php`), and `layouts/` (`app.php`, `guest.php`).

## Configure and run with XAMPP

1. Put the project folder directly under the active XAMPP `htdocs` directory, so Apache serves it at `/TaskMate`.
2. Start **Apache** and **MySQL** in the XAMPP Control Panel.
3. Open phpMyAdmin at `http://localhost/phpmyadmin`.
   - If `taskmate_db` already exists, keep using it; do not re-import unless you intend to replace its contents.
   - If it does not exist, create a database named `taskmate_db` and import `taskmate_db.sql`.
4. Open `.env` and set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASS` to match MySQL. The default local XAMPP values are host `127.0.0.1`, database `taskmate_db`, user `root`, and an empty password.
5. On the host, visit `http://localhost/TaskMate/`. From another device on the same LAN, visit `http://192.168.43.243/TaskMate/`. Register a user, then sign in.

For LAN access, Apache must listen on the host's LAN interface and the Windows firewall must allow inbound HTTP (typically TCP port 80) on the **Private** network profile. Keep the device and host on the same trusted network; do not expose this development server to the public internet.

PHP needs the `pdo_mysql` and `mbstring` extensions enabled. For a non-local environment, use a dedicated database account with a strong password, set HTTPS, and do not use the example root credentials.

## Features

- Username/email sign-in, `password_hash` / `password_verify`, account registration, and POST-based session logout.
- Private dashboard counts for pending, in-progress, completed, overdue, and total tasks; completion progress; upcoming due dates; recent activity.
- User-scoped task create/edit/delete/complete, search, category/priority/status filters, due date and task metadata.
- User-scoped category CRUD and duplicate-name handling; deleting a category preserves tasks and clears their category using the existing FK behavior.
- Monthly and weekly deadline calendar with date selection and task links.
- Activity log limited to the signed-in user, and profile/password updates.
- CSRF tokens on state-changing forms, output escaping, parameterized database operations, and server-side validation.

All task/category/log queries scope records to the authenticated user. Activity entries are stored in the existing `activity_logs` table; no separate tables are added.

## Flutter API

The database and web application are for a **task organizer**, not an expense tracker. The API exposes the existing task, category, dashboard, calendar, activity, and account features; expense records or expense endpoints are not present in the existing schema.

### Base URL and authentication

With XAMPP serving this folder as `http://localhost/TaskMate`, the API base URL is:

```text
http://localhost/TaskMate/api/v1
```

In the Android emulator, `localhost` means the emulator itself; use `http://10.0.2.2/TaskMate/api/v1` for the development machine, or your machine's LAN address for a physical device. Use HTTPS for deployed environments.

All request and response bodies use JSON. After login or registration, store the returned bearer token in secure device storage (for example, Flutter's `flutter_secure_storage`) and send it on private routes:

```http
Authorization: Bearer <token>
Content-Type: application/json
Accept: application/json
```

Tokens are opaque PHP sessions with a seven-day expiry. They are invalidated by logout and do not require a token table or schema change. A token can also stop working if the server removes its session data; the client should return to sign-in on `401`.

### Response envelope

Every API response uses this shape:

```json
{
  "success": true,
  "data": {},
  "message": "Tasks loaded.",
  "error": null,
  "meta": null
}
```

For errors, `success` is false, `data` is null, `error` contains a stable `code` and `details`, and `meta` is null. Paginated responses include `meta.page`, `meta.per_page`, `meta.total`, and `meta.total_pages`. Validation errors return HTTP `422`; unauthenticated requests return `401`; missing resources return `404`; duplicate account/category values return `409`.

### Endpoints

| Method | Route | Auth | Purpose |
|---|---|---:|---|
| `POST` | `/auth/register` | No | Create an account and return a bearer token. JSON: `fullname`, `username`, `email`, `password`, `confirm_password`. |
| `POST` | `/auth/login` | No | Sign in with `login` (username or email) and `password`; returns a bearer token. |
| `POST` | `/auth/logout` | Yes | Revoke the current bearer session. |
| `GET` | `/auth/me` | Yes | Get the current account profile. |
| `GET` | `/profile` | Yes | Get the current account profile. |
| `PUT`, `PATCH` | `/profile` | Yes | Update `fullname`, `username`, and/or `email`. |
| `PUT` | `/profile/password` | Yes | Change password with `current_password`, `password`, and `confirm_password`. |
| `GET` | `/dashboard` | Yes | Get task counts, upcoming deadlines, recent tasks, and recent activities. |
| `GET` | `/tasks` | Yes | List tasks. Optional filters: `search`, `status`, `priority`, `category_id`; pagination: `page`, `per_page` (maximum 100). |
| `POST` | `/tasks` | Yes | Create task using `title`, optional `description`, `category_id`, `priority`, `status`, and `due_date`. |
| `GET` | `/tasks/{id}` | Yes | Get one task. |
| `PUT`, `PATCH` | `/tasks/{id}` | Yes | Update task fields. PATCH accepts partial fields. |
| `DELETE` | `/tasks/{id}` | Yes | Delete a task and record the activity. |
| `POST`, `PATCH` | `/tasks/{id}/complete` | Yes | Mark a task completed. |
| `GET` | `/categories` | Yes | List the signed-in user's categories with task counts. |
| `POST` | `/categories` | Yes | Create using `category_name` and optional `description`. |
| `PUT`, `PATCH` | `/categories/{id}` | Yes | Update category fields. |
| `DELETE` | `/categories/{id}` | Yes | Delete a category; linked tasks remain uncategorized per the existing FK. |
| `GET` | `/calendar` | Yes | Get dated tasks for a month (`view=month&date=YYYY-MM-DD`), week (`view=week&date=YYYY-MM-DD`), or explicit range (`start=YYYY-MM-DD&end=YYYY-MM-DD`, at most 366 days). |
| `GET` | `/activity` | Yes | Get the user's activity log with `page` and `per_page` pagination. |

Task status values are `Pending`, `In Progress`, and `Completed`; priorities are `Low`, `Medium`, and `High`. Dates use `YYYY-MM-DD`; nullable category, description, and due date values can be sent as `null`. Task and category lookups and mutations are always scoped to the current bearer-token user.

### Flutter request example

```dart
final response = await http.get(
  Uri.parse('$apiBase/tasks?page=1&per_page=20&status=Pending'),
  headers: {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  },
);
final body = jsonDecode(response.body) as Map<String, dynamic>;
if (response.statusCode == 200 && body['success'] == true) {
  final tasks = body['data'] as List<dynamic>;
  // Map task objects to your Flutter model.
}
```

The rewrite in `.htaccess` maps `/api/v1/...` requests to `api/index.php`. For Apache configurations where rewrite rules are disabled, enable `mod_rewrite` and `AllowOverride All`; the direct development fallback is `api/index.php?route=tasks` (include the same query parameters and bearer header).

The Flutter Android/iOS client is in [`mobileapp/`](./mobileapp/), with setup and API connection instructions in [`mobileapp/README.md`](./mobileapp/README.md).
