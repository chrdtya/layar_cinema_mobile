<?php

use Illuminate\Support\Facades\Schedule;

// Seats are also released lazily whenever a seat map is opened;
// this keeps the table tidy when nobody is browsing.
Schedule::command('bookings:expire')->everyMinute();
