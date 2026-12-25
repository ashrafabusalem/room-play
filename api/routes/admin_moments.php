<?php

use App\Http\Controllers\Admin\MomentController;
use Illuminate\Support\Facades\Route;

Route::prefix('admin/moments')->name('admin.moments.')->middleware(['auth', 'admin'])->group(function () {
    Route::get('/', [MomentController::class, 'index'])->name('index');
    Route::get('/{moment}', [MomentController::class, 'show'])->name('show');
    Route::patch('/{moment}', [MomentController::class, 'update'])->name('update');
});
