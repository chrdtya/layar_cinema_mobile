# Layar — cinema booking app (Flutter, customer side)

Talks to the Laravel API in `../cinema-api`. Start the API first (see its README).

## Run

```bash
cd cinema_app
flutter create . --platforms=ios,android   # generates native folders
flutter pub get
flutter run
```

Log in with **demo@cinema.test / password123** (pre-filled), or register a new account.

### API address

Edit `lib/config.dart` if needed:

| Device | Address used |
|---|---|
| iOS simulator | `http://127.0.0.1:8000/api` (default) |
| Android emulator | `http://10.0.2.2:8000/api` (default) |
| Real phone | set `override` to your laptop's LAN IP, e.g. `http://192.168.1.10:8000/api`, and run `php artisan serve --host=0.0.0.0` |

### Allow plain HTTP (local development only)

**Android** — in `android/app/src/main/AndroidManifest.xml`, add to the `<application>` tag:

```xml
<application
    android:usesCleartextTraffic="true"
    ... >
```

**iOS** — if requests are blocked, add to `ios/Runner/Info.plist` inside the top `<dict>`:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

Remove both before shipping to production and use HTTPS.

## Flow

1. **Movies** — now-showing carousel (3D swipe, background follows the poster colour), coming soon, search.
2. **Movie detail** — synopsis, cast, 7-day date strip, showtimes grouped by cinema with live seats-left bar.
3. **Seats** — curved glowing screen, aisles, sweetbox row, pinch to zoom, max 8 seats, live price.
4. **Checkout** — seats are held on the server for 10 minutes (countdown), choose GoPay / OVO / DANA / QRIS / card (simulated), leaving asks to release the seats.
5. **E-ticket** — ticket stub with booking code + QR-style code (decorative), cancel up to 2 h before the show.
6. **Tickets** — upcoming / history, pending bookings resume at checkout.
7. **Profile** — tickets bought, total spent, logout.

If someone else takes a seat while you are choosing, the API answers 409 and the seat map refreshes automatically.

## Structure

```
lib/
  config.dart          API base URL
  api/api.dart         HTTP client, error handling (Laravel validation messages)
  models/models.dart   Movie, ShowtimeDay, SeatMap, Booking, ...
  state/session.dart   token (shared_preferences) + current user
  ui/                  theme, poster, buttons, faux QR
  screens/             auth, shell, movies, movie_detail, seat, checkout, ticket, tickets, profile
```
