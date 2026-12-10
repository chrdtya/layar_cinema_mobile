<?php

namespace App\Console\Commands;

use App\Services\BookingService;
use Illuminate\Console\Command;

class ExpireBookings extends Command
{
    protected $signature = 'bookings:expire';

    protected $description = 'Release seats held by unpaid bookings whose hold has expired';

    public function handle(BookingService $service): int
    {
        $count = $service->releaseExpired();
        $this->info("Released {$count} expired booking(s).");

        return self::SUCCESS;
    }
}
