<?php

namespace Database\Seeders;

use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Cinema;
use App\Models\Movie;
use App\Models\Seat;
use App\Models\Showtime;
use App\Models\Studio;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $demo = User::create([
            'name' => 'Raditya Bagas',
            'email' => 'demo@cinema.test',
            'phone' => '081200002019',
            'password' => 'password123',
        ]);
        $crowd = User::create([
            'name' => 'Other Customers',
            'email' => 'crowd@cinema.test',
            'password' => Str::random(32),
        ]);

        $studios = $this->seedCinemas();
        $movies = $this->seedMovies();
        $this->seedShowtimes($studios, $movies);
        $this->seedOccupancy($crowd);
        $this->seedDemoHistory($demo);
    }

    /** @return array<Studio> */
    private function seedCinemas(): array
    {
        $cinemas = [
            ['Layar Kotabaru', 'Yogyakarta', 'Jl. Faridan M Noto 21, Kotabaru', [['Studio 1', '2D'], ['Studio 2', '2D'], ['IMAX', 'IMAX']]],
            ['Layar Seturan', 'Yogyakarta', 'Jl. Seturan Raya 88, Depok, Sleman', [['Studio 1', '2D'], ['Premiere', 'Premiere']]],
            ['Layar Jakal', 'Yogyakarta', 'Jl. Kaliurang Km 6, Sleman', [['Studio 1', '2D'], ['Studio 2', '2D']]],
        ];

        $studios = [];
        foreach ($cinemas as [$name, $city, $address, $rooms]) {
            $cinema = Cinema::create(compact('name', 'city', 'address'));
            foreach ($rooms as [$room, $format]) {
                $studios[] = $this->makeStudio($cinema, $room, $format);
            }
        }

        return $studios;
    }

    /**
     * Layout: 3 seats | aisle | 8 seats | aisle | 3 seats. Premiere rooms are smaller.
     * The last row is sweetbox (couple) seats.
     */
    private function makeStudio(Cinema $cinema, string $name, string $format): Studio
    {
        $rows = match ($format) {
            'IMAX' => 12,
            'Premiere' => 6,
            default => 10,
        };
        $blocks = $format === 'Premiere' ? [3, 4, 3] : [3, 8, 3];
        $cols = array_sum($blocks) + count($blocks) - 1;

        $studio = Studio::create([
            'cinema_id' => $cinema->id,
            'name' => $name,
            'format' => $format,
            'rows' => $rows,
            'cols' => $cols,
        ]);

        $now = now();
        $seats = [];
        for ($r = 0; $r < $rows; $r++) {
            $rowLetter = chr(65 + $r);
            $isSweetbox = $r === $rows - 1 && $format !== 'Premiere';
            $number = 1;
            $col = 0;
            foreach ($blocks as $bi => $size) {
                for ($i = 0; $i < $size; $i++) {
                    $seats[] = [
                        'studio_id' => $studio->id,
                        'row' => $rowLetter,
                        'number' => $number++,
                        'col' => $col++,
                        'type' => $isSweetbox ? 'sweetbox' : 'regular',
                        'created_at' => $now,
                        'updated_at' => $now,
                    ];
                }
                $col++; // aisle
            }
        }
        Seat::insert($seats);

        return $studio;
    }

    /** Fictional titles only. */
    private function seedMovies(): array
    {
        $data = [
            ['Senja di Ujung Rel', 'Drama, Romance', 118, '13+', 8.7, 'Ayu Lestari', 'Reza Pratama, Nadia Kirana', '#E76F51', 'now_showing', -10,
                'Two strangers keep missing the last train out of Yogyakarta, until one rainy night they decide to stop running and walk the tracks home together.'],
            ['Kabut Merapi', 'Thriller, Mystery', 106, '17+', 8.2, 'Bima Satria', 'Dimas Aditya, Sekar Ayu', '#264653', 'now_showing', -6,
                'A volcanologist returns to her village on the slopes of Merapi and finds the evacuation siren has been silenced on purpose.'],
            ['Orbit 7', 'Sci-Fi, Adventure', 134, '13+', 8.9, 'Laras Wening', 'Yoga Pratama, Ina Maharani', '#3A86FF', 'now_showing', -3,
                'The first Indonesian crew to reach a derelict station in low orbit discovers someone has been living there for years.'],
            ['Warung Tengah Malam', 'Comedy, Horror', 98, '13+', 7.8, 'Fajar Nugroho', 'Ucup Sahroni, Mira Lestari', '#8338EC', 'now_showing', -14,
                'Four friends open a late-night food stall on a street the locals avoid after midnight. Business is booming, but not with the living.'],
            ['Langkah Kecil', 'Family, Animation', 92, 'SU', 8.4, 'Putri Anjani', 'Voice: Raka, Dinda, Pak Joko', '#FFB703', 'now_showing', -20,
                'A young turtle sets off across the Java Sea to find the beach where she was born, with a very talkative crab as her guide.'],
            ['Garis Batas', 'Action, Crime', 121, '17+', 8.0, 'Arif Kurnia', 'Bayu Aksara, Tika Rahmawati', '#D62828', 'now_showing', -2,
                'An undercover officer has 48 hours to stop a smuggling ring operating out of Tanjung Priok before her cover is blown.'],
            ['Nada yang Hilang', 'Musical, Drama', 112, 'SU', 0, 'Sinta Dewi', 'Gita Savitri, Rendra Wijaya', '#06D6A0', 'coming_soon', 12,
                'A gamelan prodigy loses his hearing weeks before the biggest performance of his life.'],
            ['Pulau Terakhir', 'Adventure, Survival', 128, '13+', 0, 'Hendra Saputra', 'Arya Mahesa, Lala Pertiwi', '#118AB2', 'coming_soon', 20,
                'Stranded after a storm, a ferry crew must survive on an island that does not appear on any map.'],
            ['Rumah Nenek', 'Horror', 101, '17+', 0, 'Wulan Sari', 'Citra Ayu, Bram Hadi', '#2B2D42', 'coming_soon', 34,
                'Every Lebaran the family visits Grandma. This year, Grandma has been gone for a year, and she is still waiting for them.'],
        ];

        $movies = [];
        foreach ($data as [$title, $genre, $duration, $age, $rating, $director, $cast, $color, $status, $days, $synopsis]) {
            $movies[] = Movie::create([
                'title' => $title,
                'slug' => Str::slug($title),
                'synopsis' => $synopsis,
                'genre' => $genre,
                'duration' => $duration,
                'age_rating' => $age,
                'rating' => $rating,
                'director' => $director,
                'cast' => $cast,
                'language' => 'Indonesia',
                'poster_color' => $color,
                'status' => $status,
                'release_date' => today()->addDays($days),
            ]);
        }

        return $movies;
    }

    /** 7 days of shows, five slots a day per studio, movies rotated across rooms. */
    private function seedShowtimes(array $studios, array $movies): void
    {
        $nowShowing = array_values(array_filter($movies, fn ($m) => $m->status === 'now_showing'));
        $slots = ['10:30', '13:15', '16:00', '18:45', '21:30'];

        foreach (range(0, 6) as $day) {
            $date = today()->addDays($day);
            $weekend = $date->isWeekend();
            foreach ($studios as $si => $studio) {
                foreach ($slots as $ti => $slot) {
                    $movie = $nowShowing[($si * 2 + $ti + $day) % count($nowShowing)];
                    [$h, $m] = explode(':', $slot);
                    $base = match ($studio->format) {
                        'IMAX' => 65000,
                        'Premiere' => 95000,
                        default => 40000,
                    };
                    $price = $base + ($weekend ? 15000 : 0);
                    Showtime::create([
                        'movie_id' => $movie->id,
                        'studio_id' => $studio->id,
                        'starts_at' => $date->copy()->setTime((int) $h, (int) $m),
                        'price' => $price,
                        'sweetbox_price' => $price + 20000,
                    ]);
                }
            }
        }
    }

    /** Pre-sell some seats so seat maps look alive (more for evenings and weekends). */
    private function seedOccupancy(User $crowd): void
    {
        $showtimes = Showtime::with('studio.seats')->where('starts_at', '>', now())->get();
        foreach ($showtimes as $show) {
            $hour = (int) $show->starts_at->format('H');
            $ratio = ($hour >= 18 ? 0.45 : 0.18) + ($show->starts_at->isWeekend() ? 0.15 : 0);
            $seats = $show->studio->seats->shuffle()->take((int) round($show->studio->seats->count() * $ratio));
            if ($seats->isEmpty()) {
                continue;
            }
            $booking = Booking::create([
                'code' => 'CX'.strtoupper(Str::random(8)),
                'user_id' => $crowd->id,
                'showtime_id' => $show->id,
                'status' => 'paid',
                'seat_labels' => $seats->map(fn ($s) => $s->label)->implode(', '),
                'subtotal' => 0,
                'service_fee' => 0,
                'total' => 0,
                'payment_method' => 'qris',
                'expires_at' => now(),
                'paid_at' => now(),
            ]);
            $now = now();
            BookingSeat::insert($seats->map(fn ($s) => [
                'booking_id' => $booking->id,
                'showtime_id' => $show->id,
                'seat_id' => $s->id,
                'price' => $show->priceFor($s),
                'created_at' => $now,
                'updated_at' => $now,
            ])->all());
        }
    }

    /** One upcoming paid ticket for the demo account so "My tickets" is not empty. */
    private function seedDemoHistory(User $demo): void
    {
        $show = Showtime::with('studio.seats')
            ->where('starts_at', '>', now()->addDay())
            ->orderBy('starts_at')
            ->first();
        if (! $show) {
            return;
        }
        $taken = BookingSeat::where('showtime_id', $show->id)->pluck('seat_id')->all();
        $seats = $show->studio->seats->whereNotIn('id', $taken)->where('type', 'regular')->take(2);
        if ($seats->count() < 2) {
            return;
        }
        $subtotal = $seats->sum(fn ($s) => $show->priceFor($s));
        $booking = Booking::create([
            'code' => 'CXDEMO2026',
            'user_id' => $demo->id,
            'showtime_id' => $show->id,
            'status' => 'paid',
            'seat_labels' => $seats->map(fn ($s) => $s->label)->implode(', '),
            'subtotal' => $subtotal,
            'service_fee' => 8000,
            'total' => $subtotal + 8000,
            'payment_method' => 'gopay',
            'expires_at' => now(),
            'paid_at' => now(),
        ]);
        foreach ($seats as $s) {
            BookingSeat::create(['booking_id' => $booking->id, 'showtime_id' => $show->id, 'seat_id' => $s->id, 'price' => $show->priceFor($s)]);
        }
    }
}
