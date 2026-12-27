<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AchievementController;
use App\Http\Controllers\Api\ContentController;
use App\Http\Controllers\Api\DirectMessageController;
use App\Http\Controllers\Api\FriendController;
use App\Http\Controllers\Api\GiftController;
use App\Http\Controllers\Api\GameRequestController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\PresenceController;
use App\Http\Controllers\Api\RankingController;
use App\Http\Controllers\Api\RelationshipController;
use App\Http\Controllers\Api\RoomController;
use App\Http\Controllers\Api\RoomInvitationController;
use App\Http\Controllers\Api\RoomRewardController;
use App\Http\Controllers\Api\SearchController;
use App\Http\Controllers\Api\SpyGameController;
use App\Http\Controllers\Api\TruthOrDareController;
use App\Http\Controllers\Api\WalletController;
use Illuminate\Support\Facades\Route;

require __DIR__.'/moments.php';

/*
| Room Play API
|
| Everything here is prefixed with /api by the framework. Auth is Sanctum
| personal access tokens — the Flutter app sends `Authorization: Bearer <token>`.
*/

Route::post('/register', [AuthController::class, 'register'])
    // Coarse per-IP cap on account creation. The login endpoint has its own,
    // tighter, per-email limiter inside LoginRequest.
    ->middleware('throttle:10,1');

Route::post('/login', [AuthController::class, 'login'])
    ->middleware('throttle:20,1');

Route::post('/forgot-password', [AuthController::class, 'forgotPassword'])
    // Sending mail is expensive and abusable, so this one is deliberately tight.
    ->middleware('throttle:5,1');

Route::get('/content', ContentController::class)->middleware('throttle:120,1');
Route::get('/room-country-catalog', [RoomController::class, 'countryCatalog'])->middleware('throttle:120,1');

Route::middleware(['auth:sanctum', 'active'])->group(function () {
    Route::post('/rooms/{room}/game-invitations/{user:public_id}', [\App\Http\Controllers\Api\GameInvitationController::class, 'store'])->withoutScopedBindings()->middleware('throttle:10,1');
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/presence/heartbeat', [PresenceController::class, 'heartbeat'])->middleware('throttle:12,1');
    Route::get('/achievements', AchievementController::class);
    Route::get('/daily-missions', [\App\Http\Controllers\Api\DailyMissionController::class, 'index']);
    Route::post('/daily-missions/{key}/claim', [\App\Http\Controllers\Api\DailyMissionController::class, 'claim'])->middleware('throttle:30,1');
    Route::get('/cosmetics', [\App\Http\Controllers\Api\CosmeticController::class, 'index']);
    Route::put('/cosmetics/{key}/equip', [\App\Http\Controllers\Api\CosmeticController::class, 'equip']);
    Route::delete('/cosmetics/equipped', [\App\Http\Controllers\Api\CosmeticController::class, 'clear']);
    Route::get('/wallet', WalletController::class);
    Route::get('/rankings', RankingController::class);
    Route::get('/search', SearchController::class)->middleware('throttle:60,1');
    Route::get('/gifts', [GiftController::class, 'index']);
    Route::post('/rooms/{room}/gifts/{gift}', [GiftController::class, 'send'])->middleware('throttle:30,1');
    Route::get('/rooms/{room}/reward', [RoomRewardController::class, 'show']);
    Route::post('/rooms/{room}/reward', [RoomRewardController::class, 'claim'])->middleware('throttle:10,1');
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::patch('/notifications/read-all', [NotificationController::class, 'readAll']);
    Route::patch('/notifications/{notification}', [NotificationController::class, 'read']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/rooms', [RoomController::class, 'index']);
    Route::get('/rooms/{room}/active-games', [\App\Http\Controllers\Api\RoomActiveGamesController::class, 'index']);
    Route::get('/room-countries', [RoomController::class, 'countries']);
    Route::get('/rooms/{room}/board-games/{game}', [\App\Http\Controllers\Api\BoardGameController::class, 'show'])->whereIn('game', ['pool', 'ludo', 'cards']);
    Route::post('/rooms/{room}/board-games/{game}', [\App\Http\Controllers\Api\BoardGameController::class, 'store'])->whereIn('game', ['pool', 'ludo', 'cards']);
    Route::post('/board-game-sessions/{session}/join', [\App\Http\Controllers\Api\BoardGameController::class, 'join']);
    Route::post('/board-game-sessions/{session}/start', [\App\Http\Controllers\Api\BoardGameController::class, 'start']);
    Route::post('/board-game-sessions/{session}/action', [\App\Http\Controllers\Api\BoardGameController::class, 'action'])->middleware('throttle:60,1');
    Route::post('/board-game-sessions/{session}/finish', [\App\Http\Controllers\Api\BoardGameController::class, 'finish']);
    Route::get('/favorite-rooms', [\App\Http\Controllers\Api\RoomFavoriteController::class, 'index']);
    Route::put('/rooms/{room}/favorite', [\App\Http\Controllers\Api\RoomFavoriteController::class, 'store']);
    Route::delete('/rooms/{room}/favorite', [\App\Http\Controllers\Api\RoomFavoriteController::class, 'destroy']);
    Route::get('/rooms/{room}/followers', [\App\Http\Controllers\Api\RoomFavoriteController::class, 'followers']);
    Route::post('/rooms', [RoomController::class, 'store'])->middleware('throttle:10,1');
    Route::get('/rooms/{room}', [RoomController::class, 'show']);
    Route::post('/rooms/{room}/music-uploads', [\App\Http\Controllers\Api\RoomMusicUploadController::class, 'store'])->middleware('throttle:6,1');
    Route::get('/rooms/{room}/music-uploads', [\App\Http\Controllers\Api\RoomMusicUploadController::class, 'index']);
    Route::get('/music-tracks', [\App\Http\Controllers\Api\RoomMusicController::class, 'tracks']);
    Route::get('/rooms/{room}/challenge', [\App\Http\Controllers\Api\RoomChallengeController::class, 'show']);
    Route::post('/rooms/{room}/challenge', [\App\Http\Controllers\Api\RoomChallengeController::class, 'start'])->middleware('throttle:10,1');
    Route::delete('/rooms/{room}/challenge', [\App\Http\Controllers\Api\RoomChallengeController::class, 'stop']);
    Route::post('/rooms/{room}/seat-reaction', [RoomController::class, 'seatReaction'])->middleware('throttle:20,1');
    Route::get('/rooms/{room}/music', [\App\Http\Controllers\Api\RoomMusicController::class, 'snapshot']);
    Route::put('/rooms/{room}/music', [\App\Http\Controllers\Api\RoomMusicController::class, 'start'])->middleware('throttle:20,1');
    Route::patch('/rooms/{room}/music', [\App\Http\Controllers\Api\RoomMusicController::class, 'control'])->middleware('throttle:60,1');
    Route::post('/rooms/{room}/join', [RoomController::class, 'join']);
    Route::get('/rooms/{room}/pin', [RoomController::class, 'showPin']);
    Route::patch('/rooms/{room}/pin', [RoomController::class, 'updatePin']);
    Route::get('/rooms/{room}/group-members', [RoomController::class, 'groupMembers']);
    Route::post('/rooms/{room}/group-members/{user:public_id}', [RoomController::class, 'grantGroupMembership'])->withoutScopedBindings();
    Route::get('/rooms/{room}/group-requests', [RoomController::class, 'groupRequests']);
    Route::patch('/rooms/{room}/group-requests/{user:public_id}', [RoomController::class, 'respondGroupRequest'])->withoutScopedBindings();
    Route::post('/rooms/{room}/group-membership', [RoomController::class, 'joinGroup']);
    Route::patch('/rooms/{room}/members/{user:public_id}/microphone-lock', [RoomController::class, 'lockMicrophone'])->withoutScopedBindings();
    Route::get('/room-membership-invitations', [RoomController::class, 'membershipInvitations']);
    Route::patch('/rooms/{room}/group-invitation', [RoomController::class, 'respondMembershipInvitation']);
    Route::delete('/rooms/{room}/group-membership', [RoomController::class, 'leaveGroup']);
    Route::delete('/rooms/{room}/leave', [RoomController::class, 'leave']);
    Route::put('/rooms/{room}/seats/{position}', [RoomController::class, 'takeSeat']);
    Route::post('/rooms/{room}/speaker-invitations/{user:public_id}', [RoomController::class, 'inviteSpeaker'])->withoutScopedBindings()->middleware('throttle:10,1');
    Route::patch('/rooms/{room}/speaker-invitations/{invitation}', [RoomController::class, 'respondToSpeakerInvitation'])->whereUuid('invitation')->middleware('throttle:15,1');
    Route::delete('/rooms/{room}/seat', [RoomController::class, 'leaveSeat']);
    Route::patch('/rooms/{room}/microphone', [RoomController::class, 'microphone']);
    Route::patch('/rooms/{room}/seats/{position}/lock', [RoomController::class, 'lockSeat']);
    Route::patch('/rooms/{room}/seats/{position}/microphone-lock', [RoomController::class, 'lockSeatMicrophone']);
    Route::patch('/rooms/{room}/seats/{position}/mute', [RoomController::class, 'muteSeat']);
    Route::delete('/rooms/{room}/members/{user:public_id}', [RoomController::class, 'removeMember'])->withoutScopedBindings();
    Route::delete('/rooms/{room}/members/{user:public_id}/seat', [RoomController::class, 'removeFromSeat'])->withoutScopedBindings();
    Route::post('/rooms/{room}/bans/{user:public_id}', [RoomController::class, 'banMember'])->withoutScopedBindings();
    Route::get('/rooms/{room}/bans', [RoomController::class, 'bans']);
    Route::delete('/rooms/{room}/bans/{user:public_id}', [RoomController::class, 'unban'])->withoutScopedBindings();
    Route::patch('/rooms/{room}/settings', [RoomController::class, 'updateSettings']);
    Route::patch('/rooms/{room}/wedding', [\App\Http\Controllers\Api\RoomTypeController::class, 'wedding']);
    Route::patch('/rooms/{room}/courtroom', [\App\Http\Controllers\Api\RoomTypeController::class, 'courtroom']);
    Route::post('/rooms/{room}/image', [RoomController::class, 'uploadImage'])->middleware('throttle:10,1');
    Route::patch('/rooms/{room}/moderators/{user:public_id}', [RoomController::class, 'moderator'])->withoutScopedBindings();
    Route::delete('/rooms/{room}', [RoomController::class, 'close']);
    Route::get('/rooms/{room}/messages', [RoomController::class, 'messages']);
    Route::post('/rooms/{room}/messages', [RoomController::class, 'sendMessage'])->middleware('throttle:60,1');
    Route::post('/rooms/{room}/effects', [RoomController::class, 'sendEffect'])->middleware('throttle:20,1');
    Route::post('/rooms/{room}/game-requests', [GameRequestController::class, 'store'])->middleware('throttle:10,1');
    Route::get('/rooms/{room}/game-requests/pending', [GameRequestController::class, 'pending']);
    Route::patch('/game-requests/{gameRequest}', [GameRequestController::class, 'respond']);
    Route::get('/users/search', [DirectMessageController::class, 'search']);
    Route::get('/social/suggestions', [ProfileController::class, 'suggestions'])->middleware('throttle:60,1');
    Route::get('/social/people', [ProfileController::class, 'people'])->middleware('throttle:60,1');
    Route::get('/profiles/{user:public_id}', [ProfileController::class, 'show']);
    Route::get('/profiles/{user:public_id}/social/{kind}', [FriendController::class, 'profileSocial']);
    Route::get('/relationships/pending', [RelationshipController::class, 'pending']);
    Route::post('/profiles/{user:public_id}/relationships', [RelationshipController::class, 'request'])->middleware('throttle:20,1');
    Route::patch('/relationships/{relationship}', [RelationshipController::class, 'respond'])->middleware('throttle:30,1');
    Route::get('/profile/visitors', [ProfileController::class, 'visitors']);
    Route::patch('/profile', [ProfileController::class, 'update']);
    Route::get('/profile/blocked-users', [ProfileController::class, 'blocked']);
    Route::post('/profile/avatar', [ProfileController::class, 'avatar'])->middleware('throttle:10,1');
    Route::post('/profile/banner', [ProfileController::class, 'banner'])->middleware('throttle:10,1');
    Route::post('/profiles/{user:public_id}/follow', [ProfileController::class, 'follow']);
    Route::delete('/profiles/{user:public_id}/follow', [ProfileController::class, 'unfollow']);
    Route::post('/profiles/{user:public_id}/block', [ProfileController::class, 'block']);
    Route::delete('/profiles/{user:public_id}/block', [ProfileController::class, 'unblock']);
    Route::post('/profiles/{user:public_id}/reports', [ProfileController::class, 'report'])->middleware('throttle:10,1');
    Route::get('/social/followers', [FriendController::class, 'followers']);
    Route::delete('/social/followers/{user:public_id}', [FriendController::class, 'removeFollower'])->withoutScopedBindings();
    Route::get('/social/following', [FriendController::class, 'following']);
    Route::get('/friends', [FriendController::class, 'index']);
    Route::get('/friend-requests', [FriendController::class, 'requests']);
    Route::post('/friend-requests/{user:public_id}', [FriendController::class, 'store'])->middleware('throttle:20,1');
    Route::patch('/friend-requests/{friendRequest}', [FriendController::class, 'respond']);
    Route::delete('/friends/{user:public_id}', [FriendController::class, 'destroy']);
    Route::get('/room-invitations', [RoomInvitationController::class, 'index']);
    Route::post('/rooms/{room}/invitations/{user:public_id}', [RoomInvitationController::class, 'store'])->withoutScopedBindings()->middleware('throttle:30,1');
    Route::patch('/room-invitations/{invitation}', [RoomInvitationController::class, 'respond']);
    Route::get('/rooms/{room}/games/truth-or-dare', [TruthOrDareController::class, 'show']);
    Route::post('/rooms/{room}/games/truth-or-dare', [TruthOrDareController::class, 'store']);
    Route::post('/game-sessions/{session}/start', [TruthOrDareController::class, 'start']);
    Route::post('/game-sessions/{session}/choose', [TruthOrDareController::class, 'choose']);
    Route::post('/game-sessions/{session}/next', [TruthOrDareController::class, 'next']);
    Route::post('/game-sessions/{session}/finish', [TruthOrDareController::class, 'finish']);
    Route::get('/rooms/{room}/games/spy', [SpyGameController::class, 'show']);
    Route::post('/rooms/{room}/games/spy', [SpyGameController::class, 'store']);
    Route::post('/spy-game-sessions/{session}/start', [SpyGameController::class, 'start']);
    Route::post('/spy-game-sessions/{session}/reveal', [SpyGameController::class, 'reveal']);
    Route::get('/conversations', [DirectMessageController::class, 'index']);
    Route::post('/group-conversations', [\App\Http\Controllers\Api\GroupConversationController::class, 'store'])->middleware('throttle:10,1');
    Route::get('/group-conversations/{group}', [\App\Http\Controllers\Api\GroupConversationController::class, 'show']);
    Route::patch('/group-conversations/{group}', [\App\Http\Controllers\Api\GroupConversationController::class, 'update']);
    Route::post('/group-conversations/{group}/messages', [\App\Http\Controllers\Api\GroupConversationController::class, 'send'])->middleware('throttle:60,1');
    Route::post('/group-conversations/{group}/members/{user:public_id}', [\App\Http\Controllers\Api\GroupConversationController::class, 'add'])->withoutScopedBindings();
    Route::delete('/group-conversations/{group}/members/{user:public_id}', [\App\Http\Controllers\Api\GroupConversationController::class, 'remove'])->withoutScopedBindings();
    Route::post('/conversations', [DirectMessageController::class, 'store']);
    Route::get('/conversations/{conversation}', [DirectMessageController::class, 'show']);
    Route::post('/conversations/{conversation}/messages', [DirectMessageController::class, 'send'])->middleware('throttle:60,1');
});
