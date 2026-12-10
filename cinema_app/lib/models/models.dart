import 'package:flutter/material.dart';

int _int(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
double _double(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0;

Color hexColor(String? hex, [Color fallback = const Color(0xFF7C5CFF)]) {
  if (hex == null) return fallback;
  final h = hex.replaceAll('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? fallback : Color(v);
}

class AppUser {
  AppUser({required this.id, required this.name, required this.email, this.phone});
  final int id;
  final String name;
  final String email;
  final String? phone;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(id: _int(j['id']), name: '${j['name']}', email: '${j['email']}', phone: j['phone'] as String?);
}

class AuthResult {
  AuthResult(this.token, this.user);
  final String token;
  final AppUser user;
}

class Profile {
  Profile({required this.user, required this.tickets, required this.spent});
  final AppUser user;
  final int tickets;
  final int spent;

  factory Profile.fromJson(Map<String, dynamic> j) {
    final s = (j['stats'] as Map<String, dynamic>?) ?? const {};
    return Profile(user: AppUser.fromJson(j['user'] as Map<String, dynamic>), tickets: _int(s['tickets']), spent: _int(s['spent']));
  }
}

class Movie {
  Movie({
    required this.id,
    required this.title,
    required this.synopsis,
    required this.genre,
    required this.duration,
    required this.ageRating,
    required this.rating,
    required this.director,
    required this.cast,
    required this.language,
    required this.posterUrl,
    required this.color,
    required this.status,
    required this.releaseDate,
  });
  final int id;
  final String title;
  final String synopsis;
  final String genre;
  final int duration;
  final String ageRating;
  final double rating;
  final String director;
  final String cast;
  final String language;
  final String? posterUrl;
  final Color color;
  final String status;
  final DateTime? releaseDate;

  bool get comingSoon => status == 'coming_soon';
  String get durationText => '${duration ~/ 60}h ${duration % 60}m';

  factory Movie.fromJson(Map<String, dynamic> j) => Movie(
        id: _int(j['id']),
        title: '${j['title']}',
        synopsis: '${j['synopsis'] ?? ''}',
        genre: '${j['genre'] ?? ''}',
        duration: _int(j['duration']),
        ageRating: '${j['age_rating'] ?? 'SU'}',
        rating: _double(j['rating']),
        director: '${j['director'] ?? ''}',
        cast: '${j['cast'] ?? ''}',
        language: '${j['language'] ?? ''}',
        posterUrl: j['poster_url'] as String?,
        color: hexColor(j['poster_color'] as String?),
        status: '${j['status']}',
        releaseDate: j['release_date'] == null ? null : DateTime.tryParse('${j['release_date']}'),
      );
}

class ShowtimeSlot {
  ShowtimeSlot({required this.id, required this.startsAt, required this.time, required this.studio, required this.format, required this.price, required this.available, required this.capacity, required this.isPast});
  final int id;
  final DateTime startsAt;
  final String time;
  final String studio;
  final String format;
  final int price;
  final int available;
  final int capacity;
  final bool isPast;

  double get fill => capacity == 0 ? 0 : 1 - available / capacity;

  factory ShowtimeSlot.fromJson(Map<String, dynamic> j) => ShowtimeSlot(
        id: _int(j['id']),
        startsAt: DateTime.parse('${j['starts_at']}').toLocal(),
        time: '${j['time']}',
        studio: '${j['studio']}',
        format: '${j['format']}',
        price: _int(j['price']),
        available: _int(j['available']),
        capacity: _int(j['capacity']),
        isPast: j['is_past'] == true,
      );
}

class CinemaShowtimes {
  CinemaShowtimes({required this.id, required this.name, required this.address, required this.slots});
  final int id;
  final String name;
  final String address;
  final List<ShowtimeSlot> slots;

  factory CinemaShowtimes.fromJson(Map<String, dynamic> j) {
    final c = j['cinema'] as Map<String, dynamic>;
    return CinemaShowtimes(
      id: _int(c['id']),
      name: '${c['name']}',
      address: '${c['address']}',
      slots: (j['showtimes'] as List).map((e) => ShowtimeSlot.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class ShowtimeDay {
  ShowtimeDay({required this.date, required this.availableDates, required this.cinemas});
  final DateTime date;
  final List<DateTime> availableDates;
  final List<CinemaShowtimes> cinemas;

  factory ShowtimeDay.fromJson(Map<String, dynamic> j) => ShowtimeDay(
        date: DateTime.parse('${j['date']}'),
        availableDates: ((j['available_dates'] as List?) ?? const []).map((e) => DateTime.parse('$e')).toList(),
        cinemas: (j['cinemas'] as List).map((e) => CinemaShowtimes.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class SeatInfo {
  SeatInfo({required this.id, required this.label, required this.col, required this.type, required this.price, required this.status});
  final int id;
  final String label;
  final int col;
  final String type; // regular, sweetbox
  final int price;
  final String status; // available, taken, mine

  bool get isSweetbox => type == 'sweetbox';
  bool get isTaken => status == 'taken';

  factory SeatInfo.fromJson(Map<String, dynamic> j) =>
      SeatInfo(id: _int(j['id']), label: '${j['label']}', col: _int(j['col']), type: '${j['type']}', price: _int(j['price']), status: '${j['status']}');
}

class SeatRow {
  SeatRow({required this.row, required this.seats});
  final String row;
  final List<SeatInfo> seats;
  factory SeatRow.fromJson(Map<String, dynamic> j) => SeatRow(row: '${j['row']}', seats: (j['seats'] as List).map((e) => SeatInfo.fromJson(e as Map<String, dynamic>)).toList());
}

class SeatMap {
  SeatMap({
    required this.id,
    required this.startsAt,
    required this.price,
    required this.sweetboxPrice,
    required this.serviceFee,
    required this.maxSeats,
    required this.studio,
    required this.format,
    required this.cols,
    required this.cinema,
    required this.movie,
    required this.rows,
  });
  final int id;
  final DateTime startsAt;
  final int price;
  final int sweetboxPrice;
  final int serviceFee;
  final int maxSeats;
  final String studio;
  final String format;
  final int cols;
  final String cinema;
  final Movie movie;
  final List<SeatRow> rows;

  factory SeatMap.fromJson(Map<String, dynamic> j) {
    final st = j['studio'] as Map<String, dynamic>;
    final ci = j['cinema'] as Map<String, dynamic>;
    final mv = j['movie'];
    return SeatMap(
      id: _int(j['id']),
      startsAt: DateTime.parse('${j['starts_at']}').toLocal(),
      price: _int(j['price']),
      sweetboxPrice: _int(j['sweetbox_price']),
      serviceFee: _int(j['service_fee_per_seat']),
      maxSeats: _int(j['max_seats']),
      studio: '${st['name']}',
      format: '${st['format']}',
      cols: _int(st['cols']),
      cinema: '${ci['name']}',
      movie: Movie.fromJson((mv is Map && mv['data'] is Map ? mv['data'] : mv) as Map<String, dynamic>),
      rows: (j['rows'] as List).map((e) => SeatRow.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class Booking {
  Booking({
    required this.id,
    required this.code,
    required this.status,
    required this.seats,
    required this.seatCount,
    required this.subtotal,
    required this.serviceFee,
    required this.total,
    required this.paymentMethod,
    required this.expiresAt,
    required this.paidAt,
    required this.startsAt,
    required this.studio,
    required this.format,
    required this.cinema,
    required this.cinemaAddress,
    required this.movie,
  });
  final int id;
  final String code;
  final String status;
  final String seats;
  final int seatCount;
  final int subtotal;
  final int serviceFee;
  final int total;
  final String? paymentMethod;
  final DateTime? expiresAt;
  final DateTime? paidAt;
  final DateTime startsAt;
  final String studio;
  final String format;
  final String cinema;
  final String cinemaAddress;
  final Movie? movie;

  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';
  bool get isUpcoming => startsAt.isAfter(DateTime.now());

  factory Booking.fromJson(Map<String, dynamic> j) {
    final s = (j['showtime'] as Map<String, dynamic>?) ?? const {};
    final mv = j['movie'];
    return Booking(
      id: _int(j['id']),
      code: '${j['code']}',
      status: '${j['status']}',
      seats: '${j['seats'] ?? ''}',
      seatCount: _int(j['seat_count']),
      subtotal: _int(j['subtotal']),
      serviceFee: _int(j['service_fee']),
      total: _int(j['total']),
      paymentMethod: j['payment_method'] as String?,
      expiresAt: j['expires_at'] == null ? null : DateTime.parse('${j['expires_at']}').toLocal(),
      paidAt: j['paid_at'] == null ? null : DateTime.parse('${j['paid_at']}').toLocal(),
      startsAt: s['starts_at'] == null ? DateTime.now() : DateTime.parse('${s['starts_at']}').toLocal(),
      studio: '${s['studio'] ?? ''}',
      format: '${s['format'] ?? ''}',
      cinema: '${s['cinema'] ?? ''}',
      cinemaAddress: '${s['cinema_address'] ?? ''}',
      movie: mv is Map<String, dynamic> ? Movie.fromJson(mv) : null,
    );
  }
}
