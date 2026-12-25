<?php

use App\Http\Controllers\Api\MomentController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'active'])->prefix('moments')->group(function () {
    Route::get('/', [MomentController::class, 'index']);
    Route::get('/{moment}', [MomentController::class, 'show']);
    Route::post('/', [MomentController::class, 'store'])->middleware('throttle:10,1');
    Route::patch('/{moment}', [MomentController::class, 'update'])->middleware('throttle:20,1');
    Route::delete('/{moment}', [MomentController::class, 'destroy']);
    Route::match(['put', 'delete'], '/{moment}/like', [MomentController::class, 'like'])->middleware('throttle:60,1');
    Route::get('/{moment}/comments', [MomentController::class, 'comments']);
    Route::post('/{moment}/comments', [MomentController::class, 'comment'])->middleware('throttle:30,1');
    Route::delete('/{moment}/comments/{comment}', [MomentController::class, 'deleteComment']);
    Route::post('/{moment}/reports', [MomentController::class, 'report'])->middleware('throttle:10,1');
});
