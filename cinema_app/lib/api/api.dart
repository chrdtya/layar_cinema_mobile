import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status = 0, this.fieldErrors = const {}});
  final String message;
  final int status;
  final Map<String, List<String>> fieldErrors;

  String? field(String name) => fieldErrors[name]?.first;

  @override
  String toString() => message;
}

/// Thin client for the Laravel cinema-api.
class Api {
  Api({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;
  String? token;

  Uri _u(String path, [Map<String, String>? q]) => Uri.parse('${AppConfig.baseUrl}$path').replace(queryParameters: q);

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 15));
    } on SocketException {
      throw ApiException('Cannot reach the server. Is `php artisan serve` running?');
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw ApiException('Cannot reach the server. Check the API address in config.dart.');
    }

    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      body = null;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    var message = 'Something went wrong (${res.statusCode}).';
    final fields = <String, List<String>>{};
    if (body is Map) {
      if (body['message'] is String) message = body['message'] as String;
      final errs = body['errors'];
      if (errs is Map) {
        errs.forEach((k, v) {
          if (v is List) fields['$k'] = v.map((e) => '$e').toList();
        });
        if (fields.isNotEmpty) message = fields.values.first.first;
      }
    }
    if (res.statusCode == 401) message = 'Your session has ended. Please log in again.';
    throw ApiException(message, status: res.statusCode, fieldErrors: fields);
  }

  Future<dynamic> get(String path, [Map<String, String>? q]) => _send(() => _http.get(_u(path, q), headers: _headers));
  Future<dynamic> post(String path, [Map<String, dynamic>? data]) => _send(() => _http.post(_u(path), headers: _headers, body: jsonEncode(data ?? {})));

  // ---- auth ----
  Future<AuthResult> login(String email, String password) async {
    final j = await post('/login', {'email': email, 'password': password}) as Map<String, dynamic>;
    return AuthResult(j['token'] as String, AppUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<AuthResult> register({required String name, required String email, String? phone, required String password}) async {
    final j = await post('/register', {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'password_confirmation': password,
    }) as Map<String, dynamic>;
    return AuthResult(j['token'] as String, AppUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<Profile> me() async => Profile.fromJson(await get('/me') as Map<String, dynamic>);
  Future<void> logout() async => post('/logout');

  // ---- catalogue ----
  Future<List<Movie>> movies({String? status, String? query}) async {
    final j = await get('/movies', {
      if (status != null) 'status': status,
      if (query != null && query.isNotEmpty) 'q': query,
    }) as Map<String, dynamic>;
    return (j['data'] as List).map((e) => Movie.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ShowtimeDay> showtimes(int movieId, DateTime date) async {
    final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return ShowtimeDay.fromJson(await get('/movies/$movieId/showtimes', {'date': d}) as Map<String, dynamic>);
  }

  Future<SeatMap> seatMap(int showtimeId) async => SeatMap.fromJson(await get('/showtimes/$showtimeId') as Map<String, dynamic>);

  // ---- bookings ----
  Future<Booking> hold(int showtimeId, List<int> seatIds) async {
    final j = await post('/bookings', {'showtime_id': showtimeId, 'seat_ids': seatIds}) as Map<String, dynamic>;
    return Booking.fromJson(j['data'] as Map<String, dynamic>);
  }

  Future<Booking> pay(int bookingId, String method) async {
    final j = await post('/bookings/$bookingId/pay', {'method': method}) as Map<String, dynamic>;
    return Booking.fromJson(j['data'] as Map<String, dynamic>);
  }

  Future<Booking> cancel(int bookingId) async {
    final j = await post('/bookings/$bookingId/cancel') as Map<String, dynamic>;
    return Booking.fromJson(j['data'] as Map<String, dynamic>);
  }

  Future<List<Booking>> bookings() async {
    final j = await get('/bookings') as Map<String, dynamic>;
    return (j['data'] as List).map((e) => Booking.fromJson(e as Map<String, dynamic>)).toList();
  }
}
