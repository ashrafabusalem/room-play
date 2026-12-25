<?php

use App\Http\Controllers\Admin\AuthController as AdminAuthController;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\BannerController;
use App\Http\Controllers\Admin\OfferController;
use App\Http\Controllers\Admin\AuditController;
use App\Http\Controllers\Admin\SettingController;
use App\Http\Controllers\Admin\RoomController as AdminRoomController;
use App\Http\Controllers\Admin\UserController;
use App\Http\Controllers\Admin\ReportController;
use App\Http\Controllers\Admin\GamePromptController;
use App\Http\Controllers\Admin\GiftController;
use App\Http\Controllers\Admin\MusicTrackController;
use Illuminate\Support\Facades\Route;
use App\Models\Room;
use Illuminate\Http\Request;

require __DIR__.'/admin_moments.php';

Route::get('/', function () {
    return view('welcome');
});

Route::get('/r/{roomId}', function (Request $request, string $roomId) {
    $room = Room::where('public_id', $roomId)->whereNull('closed_at')->firstOrFail();
    $arabic = str_starts_with(strtolower($request->header('Accept-Language', 'en')), 'ar');

    return response()->view('room-link', compact('room', 'arabic'));
})->where('roomId', '[1-9][0-9]{5}')->middleware('throttle:60,1')->name('room.link');

Route::middleware('guest')->group(function () {
    Route::get('/admin/login', [AdminAuthController::class, 'create'])->name('admin.login');
    Route::post('/admin/login', [AdminAuthController::class, 'store'])->name('admin.login.store');
});

Route::prefix('admin')->name('admin.')->middleware(['auth', 'admin'])->group(function () {
    Route::get('/', DashboardController::class)->name('dashboard');
    Route::get('/engagement', [\App\Http\Controllers\Admin\EngagementController::class, 'index'])->name('engagement.index');
    Route::put('/engagement/missions/{key}', [\App\Http\Controllers\Admin\EngagementController::class, 'mission'])->name('engagement.mission');
    Route::put('/engagement/cosmetics/{key}', [\App\Http\Controllers\Admin\EngagementController::class, 'cosmetic'])->name('engagement.cosmetic');
    Route::post('/logout', [AdminAuthController::class, 'destroy'])->name('logout');
    Route::get('/account/password', [AdminAuthController::class, 'password'])->name('password.edit');
    Route::put('/account/password', [AdminAuthController::class, 'updatePassword'])->name('password.update');

    Route::get('/users', [UserController::class, 'index'])->name('users.index');
    Route::get('/users/create', [UserController::class, 'create'])->name('users.create');
    Route::post('/users', [UserController::class, 'store'])->name('users.store');
    Route::get('/users/{user}/edit', [UserController::class, 'edit'])->name('users.edit');
    Route::put('/users/{user}', [UserController::class, 'update'])->name('users.update');
    Route::post('/users/{user}/block', [UserController::class, 'toggleBlock'])->name('users.block');
    Route::put('/users/{user}/password', [UserController::class, 'password'])->name('users.password');
    Route::post('/users/{user}/coins', [UserController::class, 'coins'])->name('users.coins');
    Route::delete('/users/{user}', [UserController::class, 'destroy'])->name('users.destroy');
    Route::post('/users/{user}/restore', [UserController::class, 'restore'])->name('users.restore');
    Route::get('/reports', [ReportController::class, 'index'])->name('reports.index');
    Route::put('/reports/{report}', [ReportController::class, 'update'])->name('reports.update');

    Route::resource('banners', BannerController::class)->except('show');
    Route::resource('offers', OfferController::class)->except('show');
    Route::resource('game-prompts', GamePromptController::class)->except('show');
    Route::resource('gifts', GiftController::class)->except('show');
    Route::resource('music-tracks', MusicTrackController::class)->except(['show', 'destroy']);
    Route::get('/audit', AuditController::class)->name('audit.index');
    Route::get('/settings', [SettingController::class, 'edit'])->name('settings.edit');
    Route::put('/settings', [SettingController::class, 'update'])->name('settings.update');
    Route::get('/rooms', [AdminRoomController::class, 'index'])->name('rooms.index');
    Route::get('/rooms/{room}/edit', [AdminRoomController::class, 'edit'])->name('rooms.edit');
    Route::put('/rooms/{room}', [AdminRoomController::class, 'update'])->name('rooms.update');
    Route::put('/rooms/{room}/experience', [AdminRoomController::class, 'experience'])->name('rooms.experience');
    Route::post('/rooms/{room}/closed', [AdminRoomController::class, 'toggleClosed'])->name('rooms.closed');
    Route::post('/rooms/{room}/seats/{seat}', [AdminRoomController::class, 'toggleSeat'])->name('rooms.seats.toggle');
    Route::delete('/rooms/{room}/members/{member}', [AdminRoomController::class, 'removeMember'])->name('rooms.members.destroy');
});
