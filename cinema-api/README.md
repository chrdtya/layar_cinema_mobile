# Cinema API (Laravel + MySQL) — customer side

These files are meant to be copied **on top of a fresh Laravel project**.

## 1. Create the project

```bash
composer create-project laravel/laravel cinema-api
cd cinema-api
php artisan install:api          # installs Sanctum + routes/api.php (answer "yes" to migrations later)
```

## 2. Copy these files over it

Copy everything in this folder (`app/`, `database/`, `routes/`) into the new project and **overwrite** when asked.

## 3. MySQL

Create a database, e.g. `cinema`, then edit `.env`:

```
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=cinema
DB_USERNAME=root
DB_PASSWORD=
APP_TIMEZONE=Asia/Jakarta
```

If your Laravel version has no `APP_TIMEZONE`, set `'timezone' => 'Asia/Jakarta'` in `config/app.php`.

## 4. Migrate, seed, run

```bash
php artisan migrate:fresh --seed
php artisan serve --host=0.0.0.0 --port=8000
```

Optional, to free expired seat holds every minute (they are also freed whenever a seat map is opened):

```bash
php artisan schedule:work
```

Demo account: **demo@cinema.test / password123**

Showtimes are generated for today + 6 days, so re-run `migrate:fresh --seed` if you come back a week later.

## Endpoints

All requests: header `Accept: application/json`. Protected routes: `Authorization: Bearer <token>`.

| Method | Path | Auth | Notes |
|---|---|---|---|
| POST | /api/register | – | name, email, phone?, password, password_confirmation |
| POST | /api/login | – | email, password → token |
| GET | /api/me | ✓ | profile + ticket stats |
| POST | /api/logout | ✓ | revokes current token |
| GET | /api/movies?status=now_showing\|coming_soon&q= | – | list |
| GET | /api/movies/{id} | – | detail |
| GET | /api/movies/{id}/showtimes?date=YYYY-MM-DD | – | grouped by cinema + available dates |
| GET | /api/showtimes/{id} | – (optional) | seat map with live status: available / taken / mine |
| GET | /api/bookings | ✓ | my bookings |
| POST | /api/bookings | ✓ | showtime_id, seat_ids[] → holds seats for 10 minutes (status pending) |
| GET | /api/bookings/{id} | ✓ | detail |
| POST | /api/bookings/{id}/pay | ✓ | method: gopay, ovo, dana, qris, card (simulated payment) |
| POST | /api/bookings/{id}/cancel | ✓ | pending, or paid up to 2 h before the show |

## How double-booking is prevented

1. `POST /bookings` runs in a DB transaction and locks the showtime row (`SELECT … FOR UPDATE`), so two requests for the same show are processed one after another.
2. `booking_seats` has a unique key on `(showtime_id, seat_id)`; if anything slips through, MySQL rejects it and the API answers **409** "seat was just taken".
3. Unpaid holds expire after 10 minutes; their `booking_seats` rows are deleted so the seats become available again.

## Tables

`users` (+phone) · `cinemas` · `studios` · `seats` · `movies` · `showtimes` · `bookings` · `booking_seats` · `personal_access_tokens` (Sanctum)
