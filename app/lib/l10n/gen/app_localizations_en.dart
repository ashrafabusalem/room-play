// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get roomLeaveFailed =>
      'Couldn\'t confirm leaving the room. Check your connection and try again.';

  @override
  String get momentsTitle => 'Moments';

  @override
  String get roomChatExpand => 'Expand chat';

  @override
  String get roomChatCollapse => 'Shrink chat';

  @override
  String get momentsExplore => 'Explore';

  @override
  String get momentsFollowing => 'Following';

  @override
  String get momentsNew => 'Share a moment';

  @override
  String get momentsCaption => 'What\'s happening?';

  @override
  String get momentsPublish => 'Publish';

  @override
  String get momentsAddPhoto => 'Add photo';

  @override
  String get momentsRemovePhoto => 'Remove photo';

  @override
  String get momentsClosePhoto => 'Close photo';

  @override
  String get momentsPhotoHint =>
      'Up to 4 photos · JPG, PNG or WebP · 24 MB each · up to 6000 × 6000 pixels';

  @override
  String get momentsEmpty => 'No moments yet. Be the first to share!';

  @override
  String get momentsFollowingEmpty =>
      'Follow people from their profiles to see their moments here.';

  @override
  String get momentsError =>
      'Couldn\'t complete that. Check your connection and try again.';

  @override
  String get momentsMore => 'Load more';

  @override
  String get momentsComments => 'Comments';

  @override
  String get momentsCommentHint => 'Write a comment…';

  @override
  String get momentsReply => 'Reply';

  @override
  String get momentsCancelReply => 'Cancel reply';

  @override
  String momentsReplyTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get momentsSend => 'Send';

  @override
  String get momentsNoComments => 'Start the conversation.';

  @override
  String get momentsDelete => 'Delete';

  @override
  String get momentsEdit => 'Edit post';

  @override
  String get momentsSave => 'Save changes';

  @override
  String get momentsEditHint =>
      'Edit your post text. Your photos will stay as they are.';

  @override
  String get momentsDeleteConfirm => 'Delete this content?';

  @override
  String get momentsReport => 'Report post or comment';

  @override
  String get momentsReportHint =>
      'Tell us what happened. For a comment, include the author\'s name.';

  @override
  String get momentsReportSent => 'Report sent for review.';

  @override
  String get momentsPhotoError =>
      'Choose a JPG, PNG or WebP image up to 24 MB and 6000 × 6000 pixels.';

  @override
  String get momentsLike => 'Like';

  @override
  String get momentsUnlike => 'Unlike';

  @override
  String get momentsOptions => 'More options';

  @override
  String get momentsDiscard => 'Discard this draft?';

  @override
  String get momentsKeep => 'Keep editing';

  @override
  String get momentsPublic =>
      'Public posts are visible to the community. Do not share private information.';

  @override
  String get catalogSeatsHint =>
      'This game needs seated players. Enter the room, take a seat, then tap Game.';

  @override
  String get catalogIntro => 'Pick a game. Bring your room together.';

  @override
  String get catalogSearch => 'Search games';

  @override
  String get catalogLocal => 'On this phone';

  @override
  String get catalogNoResults => 'No games match your search.';

  @override
  String get catalogTwo => '2 players';

  @override
  String get catalogTwoFour => '2–4 players';

  @override
  String get catalogThreePlus => '3+ seated players';

  @override
  String get catalogTwoPlus => '2+ seated players';

  @override
  String get catalogPool =>
      'Line up your shot, control the spin and clear the table.';

  @override
  String get catalogLudo =>
      'Race home, capture rivals and make every roll count.';

  @override
  String get catalogSpy =>
      'One secret word. One hidden spy. Find out who is bluffing.';

  @override
  String get catalogTruth =>
      'Take turns with revealing questions and playful challenges.';

  @override
  String get catalogCards =>
      'Match colours, play wild cards and be first to empty your hand.';

  @override
  String get catalogPending => 'Not live yet';

  @override
  String get catalogCreate => 'Create game';

  @override
  String get catalogJoin => 'Join game';

  @override
  String get catalogHostHint =>
      'Choose your room, then create or resume its game lobby. Players join before you start.';

  @override
  String get catalogJoinHint =>
      'Choose a room to enter its game. The host opens the lobby; a match may not have started yet.';

  @override
  String get catalogNoHostRoom => 'You don’t have an open room yet.';

  @override
  String get catalogNewRoom => 'Create a room';

  @override
  String catalogMembers(int count) {
    return '$count people in room';
  }

  @override
  String get cardsTitle => 'Color Clash';

  @override
  String get cardsLobby =>
      '2–4 players · Private hands · First to empty their hand wins';

  @override
  String get cardsHand => 'Your hand';

  @override
  String get cardsDraw => 'Draw a card';

  @override
  String get cardsPass => 'Keep card & pass';

  @override
  String get cardsDeclare => 'Call ONE! before playing your second-last card';

  @override
  String get cardsChooseColor => 'Choose the next colour';

  @override
  String get cardsRed => 'Red';

  @override
  String get cardsGreen => 'Green';

  @override
  String get cardsYellow => 'Yellow';

  @override
  String get cardsBlue => 'Blue';

  @override
  String get cardsWild => 'Wild';

  @override
  String get cardsSkip => 'Skip';

  @override
  String get cardsReverse => 'Reverse';

  @override
  String get cardsDrawTwo => 'Draw two';

  @override
  String get cardsDrawFour => 'Wild draw four';

  @override
  String cardsCount(int count) {
    return '$count cards';
  }

  @override
  String get cardsHint =>
      'Tap a highlighted card to play. Match colour or symbol.';

  @override
  String get cardsRules =>
      'Match the current colour or symbol. Wild cards choose a colour. Draw two and draw four make the next player draw and skip; penalties cannot stack. A wild draw four is legal only if you hold no card of the current colour. Reverse acts as skip with two players. Draw once, then play only that new card or pass. Enable ONE! before leaving yourself one card, or receive two penalty cards. First empty hand wins. These are Color Clash house rules, without challenges or match scoring.';

  @override
  String get ludoGameEnded => 'The host ended this game.';

  @override
  String get ludoTitle => 'Ludo';

  @override
  String get ludoClose => 'Close';

  @override
  String get ludoConnectionError =>
      'Couldn\'t update the game. Reconnect and retry.';

  @override
  String get ludoCreate => 'Create game';

  @override
  String ludoDiceValue(int value) {
    return 'Dice: $value';
  }

  @override
  String ludoHomeCount(int count) {
    return '$count/4 home';
  }

  @override
  String get ludoJoin => 'Join as player';

  @override
  String get ludoLobbyBody =>
      'Two to four members can join. The host starts the game; other members can watch.';

  @override
  String get ludoLobbyTitle => 'Ludo lobby';

  @override
  String get ludoLocalPractice => 'Local game · Share this phone';

  @override
  String ludoMoveToken(int number) {
    return 'Move token $number';
  }

  @override
  String get ludoNewGame => 'New game';

  @override
  String ludoPlayer(int number) {
    return 'Player $number';
  }

  @override
  String ludoPlayerCount(int count) {
    return '$count players';
  }

  @override
  String get ludoRetry => 'Retry';

  @override
  String get ludoRoll => 'Roll dice';

  @override
  String get ludoRollHint => 'Roll the dice to begin your turn.';

  @override
  String get ludoRulesTitle => 'How to play';

  @override
  String get ludoRules =>
      'Roll a six to bring a token out. Move clockwise, then enter your own home lane. Land on an opponent to send their token back to its yard. Star squares and starting squares are safe. An exact roll is required to finish. Bring all four tokens home to win.\n\nA six, capture or finished token grants an extra turn. Three consecutive sixes forfeit the turn. Tokens can share squares; this version has no blockades.';

  @override
  String get ludoSpectating => 'Watching the room game';

  @override
  String get ludoStart => 'Start game';

  @override
  String ludoTurn(String name) {
    return '$name\'s turn';
  }

  @override
  String get ludoWaitingHost => 'Waiting for the host…';

  @override
  String ludoWinner(String name) {
    return '$name wins!';
  }

  @override
  String get ludoChooseToken => 'Choose a highlighted token.';

  @override
  String get ludoEndGame => 'End game';

  @override
  String get ludoEndConfirm => 'End this game for everyone?';

  @override
  String get ludoConfirm => 'Confirm';

  @override
  String get ludoCancel => 'Cancel';

  @override
  String get boardGameLobby => 'Game lobby';

  @override
  String get boardGameRetry => 'Retry';

  @override
  String get boardGameCreate => 'Create game';

  @override
  String get boardGameJoin => 'Join as player';

  @override
  String get boardGameStart => 'Start game';

  @override
  String get boardGameJoined => 'You\'re in! Waiting for the host to start.';

  @override
  String get boardGameWaitHost => 'Waiting for the room host to create a game.';

  @override
  String get boardGameRoomMatch => 'Room match';

  @override
  String get boardGameLocal => 'Play on this phone';

  @override
  String get boardGameSending => 'Confirming your move…';

  @override
  String get boardGameConnectionLost => 'Connection interrupted. Reconnecting…';

  @override
  String get boardGameActionFailed =>
      'Move not confirmed. Refreshing the game…';

  @override
  String boardGameWinner(String name) {
    return '$name wins!';
  }

  @override
  String boardGameTurn(String name) {
    return '$name\'s turn · Watching';
  }

  @override
  String get boardGameFinished => 'Game ended';

  @override
  String get boardGameEnd => 'End game';

  @override
  String get boardGameEndConfirm =>
      'The current game will end for everyone. Continue?';

  @override
  String get boardGameConfirm => 'Confirm';

  @override
  String get boardGameCancel => 'Cancel';

  @override
  String get poolRoomLobbyHint =>
      'Four players join for 2 vs 2. Slots 1 and 3 are Team 1; slots 2 and 4 are Team 2. The host starts when all four are ready.';

  @override
  String get poolRoomSinglesHint =>
      'Two players join for 1 vs 1. The host starts when both are ready.';

  @override
  String get poolChooseFormat => 'Choose match format';

  @override
  String get poolSinglesMatch => '1 vs 1 · Room match';

  @override
  String get poolChangeFormat => 'Change format';

  @override
  String get poolChangeFormatConfirm =>
      'This will close the current lobby. Players will need to join again. Continue?';

  @override
  String get poolTitle => '8 BALL';

  @override
  String get poolLocalMatch => 'Two players · One phone';

  @override
  String get poolDoublesMatch => '2 vs 2 · Room match';

  @override
  String poolTeam(int number) {
    return 'Team $number';
  }

  @override
  String poolTeamWinner(int number) {
    return 'Team $number wins!';
  }

  @override
  String poolPlayer(int number) {
    return 'Player $number';
  }

  @override
  String poolWinner(int number) {
    return 'Player $number wins!';
  }

  @override
  String get poolOpenTable => 'Open table';

  @override
  String get poolRolling => 'Balls in motion…';

  @override
  String get poolBallInHand => 'Touch a clear spot to place the cue ball';

  @override
  String get poolNoContact => 'Foul: no ball contacted';

  @override
  String get poolWrongBall => 'Foul: wrong ball first';

  @override
  String get poolNoRail => 'Foul: no rail after contact';

  @override
  String get poolIllegalBreak => 'Foul: insufficient break';

  @override
  String get poolCallPocket => 'Tap a pocket to call the 8, then aim';

  @override
  String get poolBreakHint =>
      'Aim at the rack. Pull the power bar down and release to break.';

  @override
  String get poolAimHint =>
      'Touch to aim · Pull power down and release to shoot';

  @override
  String get poolPullRelease => 'Pull down for power, release to shoot';

  @override
  String get poolFineAim => 'Fine aim';

  @override
  String get poolSpin => 'Cue spin';

  @override
  String get poolCenterSpin => 'Centre';

  @override
  String get poolMute => 'Mute sounds';

  @override
  String get poolUnmute => 'Enable sounds';

  @override
  String get poolHowTo => 'How to play';

  @override
  String get poolBackToGame => 'Back to game';

  @override
  String get poolModeHelp =>
      'Start a fresh rack? Play against a friend on this phone, or practise alone.';

  @override
  String get poolRulesHelp =>
      'Touch the table to aim. Use fine aim for small adjustments. Pull the left power bar down and release to shoot. On the spin ball, top means follow, bottom means draw, and the sides add side spin.\n\nTwo-player casual rules: the table stays open after the break. The first legal coloured pot assigns solids or stripes. Keep your turn when you legally pot your group. A scratch, wrong first contact, or no rail after contact gives the other player ball in hand. A break needs a pot or four object balls to rails.\n\nClear your group before attempting the 8. Tap its intended pocket before shooting. Pocketing the 8 early, in another pocket, or with a foul loses. An 8 on the break is re-spotted. Only the 8 requires a called pocket in this casual mode.\n\nPractice: pocket all coloured balls before the 8. No turns or groups.';

  @override
  String get poolDoublesRulesHelp =>
      'Four players form two teams: slots 1 and 3 versus slots 2 and 4. Teammates share solids or stripes and alternate shots whenever their team keeps the turn. A miss or foul passes the turn to the other team.\n\nThe table stays open after the break. The first legal coloured pot assigns each team\'s group. A scratch, wrong first contact, or no rail after contact gives the other team ball in hand. Clear your team\'s group before the 8 and tap its intended pocket before shooting. Pocketing the 8 early, in another pocket, or with a foul loses for the team.\n\nTouch the table to aim, then pull the power bar down and release to shoot. Use fine aim and cue spin for more control.';

  @override
  String get favoriteRooms => 'Favourite rooms';

  @override
  String get saveRoom => 'Save room';

  @override
  String get unsaveRoom => 'Remove from favourites';

  @override
  String get noFavoriteRooms => 'Save rooms with the star to find them here.';

  @override
  String get friendsOnline => 'Friends online';

  @override
  String get friendOnline => 'Online';

  @override
  String get friendOffline => 'Offline';

  @override
  String get joinFriend => 'Join friend';

  @override
  String get poolPractice => '8-ball · Practice';

  @override
  String get poolInstructions =>
      'Touch the table to aim, set the power, then shoot. Pocket all coloured balls before the 8. After a scratch, touch a clear spot to place the cue ball.';

  @override
  String get poolPower => 'Shot power';

  @override
  String get poolShoot => 'Shoot';

  @override
  String get poolReset => 'New rack';

  @override
  String get poolWon => 'Table cleared!';

  @override
  String get poolLost => '8-ball pocketed too early. Try a new rack.';

  @override
  String get poolScratch => 'Scratch — touch the table to place the cue ball.';

  @override
  String get languageName => 'English';

  @override
  String get navHome => 'Home';

  @override
  String get navRooms => 'Rooms';

  @override
  String get navMessages => 'Messages';

  @override
  String get navProfile => 'Profile';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get rankingsTitle => 'Rankings';

  @override
  String get rankingsWeekly => 'This week';

  @override
  String get rankingsAllTime => 'All time';

  @override
  String get rankingsTopSenders => 'Top senders';

  @override
  String get rankingsTopReceivers => 'Top receivers';

  @override
  String get rankingsEmpty => 'No gifts have been sent yet';

  @override
  String rankingsGold(int amount) {
    return '$amount Gold';
  }

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsEmpty => 'You\'re all caught up';

  @override
  String get notificationsSomeone => 'Someone';

  @override
  String notificationNewFollower(String name) {
    return '$name started following you';
  }

  @override
  String notificationFriendRequest(String name) {
    return '$name sent you a friend request';
  }

  @override
  String notificationFriendAccepted(String name) {
    return '$name accepted your friend request';
  }

  @override
  String notificationRoomInvitation(String name) {
    return '$name invited you to a room';
  }

  @override
  String notificationDirectMessage(String name) {
    return 'New message from $name';
  }

  @override
  String notificationRoomMention(String name, String room) {
    return '$name mentioned you in $room';
  }

  @override
  String notificationRoomMessage(String name, String room) {
    return '$name wrote in your room $room';
  }

  @override
  String get notificationView => 'View';

  @override
  String get categoryGames => 'Games';

  @override
  String get categoryVoiceRooms => 'Voice Rooms';

  @override
  String get categoryParty => 'Party';

  @override
  String get categoryEvents => 'Events';

  @override
  String get sectionPopularGames => 'Popular Games';

  @override
  String get sectionRecommendedRooms => 'Recommended Rooms';

  @override
  String get homeRoomsLoading => 'Loading rooms…';

  @override
  String get homeRoomsUnavailable =>
      'Couldn\'t load rooms. Check your connection and try again.';

  @override
  String get homeRoomsRetry => 'Try again';

  @override
  String get homeRoomsEmpty => 'No live rooms yet.';

  @override
  String get sectionQuickStart => 'Quick Start';

  @override
  String get actionSeeAll => 'See All';

  @override
  String get actionMore => 'More';

  @override
  String get actionSearch => 'Search';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search people, names, rooms, or IDs';

  @override
  String get searchPrompt =>
      'Search for a person by name or ID, or find a room by name or ID.';

  @override
  String get searchRoomHint => 'Room name or 6-digit ID';

  @override
  String get searchRoomPrompt =>
      'Search by room name or 6-digit ID, or choose a suggested room below.';

  @override
  String get searchRoomSuggestions => 'Suggested rooms';

  @override
  String get searchRoomNoSuggestions =>
      'No suggested rooms right now. Try a room name or its 6-digit ID.';

  @override
  String get searchRoomEmpty =>
      'No matching rooms. Try another name or room ID.';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchPeople => 'People';

  @override
  String get searchRooms => 'Rooms';

  @override
  String get searchEmpty => 'No matching people or rooms';

  @override
  String searchUserId(String id) {
    return 'ID $id';
  }

  @override
  String searchRoomDetails(String id, int count) {
    return 'Room $id · $count members';
  }

  @override
  String get actionPlay => 'Play';

  @override
  String playersPlaying(String count) {
    return '$count playing';
  }

  @override
  String get bannerPlayGamesTitle => 'Play Games\nMake Friends';

  @override
  String get bannerPlayGamesSubtitle =>
      'Find a game. Join a room.\nPlay together.';

  @override
  String get bannerPlayGamesCta => 'Start Now';

  @override
  String get gameInvite => 'Invite to game';

  @override
  String get gameInviteHint =>
      'Invite friends or room members. They can join the lobby, or watch if the match has started.';

  @override
  String get gameInviteEmpty =>
      'No friends or other room members to invite yet.';

  @override
  String get gameInviteFailed =>
      'Couldn\'t send this invitation. Please try again.';

  @override
  String gameInvitation(String name) {
    return '$name invited you to a game';
  }

  @override
  String get gameInvitationExpired =>
      'This invitation has expired or the room is unavailable.';

  @override
  String gameRewardEarned(int gold) {
    return '+$gold Gold earned';
  }

  @override
  String get gameRewardNotEligible =>
      'No gold awarded: participation, duration or daily-limit requirements were not met.';

  @override
  String get gameRewardHistory => 'Game completion reward';

  @override
  String get homeLinkError => 'This link could not be opened.';

  @override
  String get homeOffersTitle => 'Events & offers';

  @override
  String get homeOffersEmpty =>
      'No active events or offers right now. Check back soon.';

  @override
  String get homeOffersError => 'Couldn\'t load offers. Please try again.';

  @override
  String get homeOpenOffer => 'View offer';

  @override
  String get bannerTournamentTitle => 'Party with\nfriends';

  @override
  String get bannerTournamentSubtitle =>
      'Discover Spy and Truth or Dare\nin your room.';

  @override
  String get bannerTournamentCta => 'Party games';

  @override
  String get bannerHostTitle => 'Your room.\nYour people.';

  @override
  String get bannerHostSubtitle => 'Open a voice room and grow\nyour audience.';

  @override
  String get bannerHostCta => 'Create Room';

  @override
  String roomIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get roomTagChatting => 'Chatting';

  @override
  String get roomFollow => 'Follow';

  @override
  String get roomLike => 'Like room';

  @override
  String get roomUnlike => 'Unlike room';

  @override
  String get roomMuteMember => 'Mute microphone';

  @override
  String get roomManageMembers => 'Manage members';

  @override
  String get roomMembers => 'Members';

  @override
  String get roomJoined => 'Joined';

  @override
  String get roomKeepGroup => 'Keep';

  @override
  String get roomKeepGroupBody => 'Keep this room open in a floating bubble.';

  @override
  String roomReturnToRoom(String roomName) {
    return 'Return to $roomName';
  }

  @override
  String get roomMusicTitle => 'Room music';

  @override
  String get roomMusicShort => 'Music';

  @override
  String get roomMusicLibrary => 'Music library';

  @override
  String get roomMusicYouTube => 'YouTube link';

  @override
  String get roomMusicLinkHint => 'Paste a YouTube video link';

  @override
  String get roomMusicStart => 'Play for room';

  @override
  String get roomMusicOwnerOnly =>
      'The room owner and moderators can choose and control music.';

  @override
  String get roomMusicNoTracks =>
      'No approved tracks yet. Add them in the admin dashboard.';

  @override
  String get roomMusicTapPlay =>
      'If playback is blocked, tap Play on the visible video.';

  @override
  String get roomMusicMovePlayer => 'Drag video';

  @override
  String get roomMusicClosePlayer => 'Close video and pause audio here';

  @override
  String get roomMusicReopenPlayer => 'Show room video again';

  @override
  String get roomMusicPause => 'Pause';

  @override
  String get roomMusicPrevious => 'Previous track';

  @override
  String get roomMusicNext => 'Next track';

  @override
  String get roomMusicResume => 'Resume';

  @override
  String get roomMusicStop => 'Stop';

  @override
  String get roomMusicNotPlaying => 'No music playing';

  @override
  String get roomMusicInvalidLink => 'Enter a valid YouTube video link.';

  @override
  String get roomMusicUnavailable => 'Could not update room music. Try again.';

  @override
  String get roomMusicNowPlaying => 'Now playing';

  @override
  String get roomMusicRightsNotice =>
      'YouTube videos stay visible while playing. Approved library tracks can play as audio.';

  @override
  String get roomLeaveGroup => 'Leave group';

  @override
  String get roomLeaveGroupBody =>
      'Remove your membership and leave this room. It will disappear from Mine.';

  @override
  String get roomLeaveRoomKeepMembership =>
      'Exit this room. Your group membership stays.';

  @override
  String get roomMakeGroupMember => 'Make group member';

  @override
  String get roomGroupMemberAdded => 'Added as a group member';

  @override
  String get profileSettingsTitle => 'Profile settings';

  @override
  String get roomFollowing => 'Following';

  @override
  String get roomSeatOpen => 'Open';

  @override
  String get roomSeatLocked => 'Locked';

  @override
  String get roomTakeSeat => 'Take this seat';

  @override
  String get roomLeaveSeat => 'Leave seat';

  @override
  String get roomLockSeat => 'Lock seat';

  @override
  String get roomUnlockSeat => 'Unlock seat';

  @override
  String get roomViewProfile => 'View profile';

  @override
  String get roomRemoveFromSeat => 'Remove from seat';

  @override
  String get roomCloseMicrophone => 'Close microphone';

  @override
  String get roomOpenMicrophone => 'Open microphone';

  @override
  String get roomRemoveMember => 'Remove from room';

  @override
  String get roomBanMember => 'Remove and ban';

  @override
  String get roomBannedUsers => 'Banned users';

  @override
  String get roomNoBannedUsers => 'No one is banned from this room.';

  @override
  String get roomRestrictedUsers => 'Room blacklist';

  @override
  String get roomBanPermanent => 'Permanent room ban';

  @override
  String get roomKickFiveMinutes => 'Remove for 5 minutes';

  @override
  String get roomKickFifteenMinutes => 'Remove for 15 minutes';

  @override
  String get roomInviteToSpeak => 'Invite to speak';

  @override
  String get roomSpeakerInviteTitle => 'Invitation to speak';

  @override
  String roomSpeakerInviteBody(String name) {
    return '$name invited you to take a seat. Your microphone will stay muted until you turn it on.';
  }

  @override
  String get roomSpeakerIgnore => 'Ignore';

  @override
  String get roomSpeakerAccept => 'Take a seat';

  @override
  String get roomSpeakerInviteSent => 'Invitation to speak sent';

  @override
  String get roomSpeakerUnavailable =>
      'The invitation or microphone seat is no longer available.';

  @override
  String get roomFavoriteUsers => 'People who liked this room';

  @override
  String get roomNoFavoriteUsers => 'No one has liked this room yet.';

  @override
  String notificationRoomFavorited(String name) {
    return '$name liked your room';
  }

  @override
  String roomRemovedUntil(String date) {
    return 'Removed until $date';
  }

  @override
  String get roomUnban => 'Unban';

  @override
  String get roomSettingsTitle => 'Room settings';

  @override
  String get roomSettingsDetails => 'Room details';

  @override
  String get roomSettingsAccess => 'Discovery & access';

  @override
  String get roomSettingsAppearance => 'Appearance';

  @override
  String get roomSettingsManagement => 'Management';

  @override
  String get roomLockEntry => 'Lock room entry';

  @override
  String get roomPinSettings => 'Room PIN';

  @override
  String get roomPinProtected => 'PIN required';

  @override
  String get roomPinEntryTitle => 'Enter room PIN';

  @override
  String get roomPinEnter => 'Enter room';

  @override
  String get roomPinEntryBody =>
      'Ask the room owner or a moderator for the six-digit PIN.';

  @override
  String get roomPinHint => 'Six-digit PIN';

  @override
  String get roomPinShow => 'Show PIN';

  @override
  String get roomPinHide => 'Hide PIN';

  @override
  String get roomPinInvalid => 'Incorrect room PIN. Try again.';

  @override
  String get roomPinTooMany => 'Too many attempts. Try again later.';

  @override
  String get roomPinManageBody =>
      'Only the room owner and moderators can view the current PIN.';

  @override
  String get roomPinCurrent => 'Current PIN';

  @override
  String get roomPinNeedsReset =>
      'Set the PIN again once to make it visible here.';

  @override
  String get roomPinLoadFailed => 'Couldn\'t load the current PIN.';

  @override
  String get roomPinRetry => 'Try again';

  @override
  String get roomPinSet => 'Set PIN';

  @override
  String get roomPinRemove => 'Remove PIN';

  @override
  String get roomPinSaved => 'Room PIN updated';

  @override
  String get roomPinRemoved => 'Room PIN removed';

  @override
  String get roomCloseRoom => 'Close room';

  @override
  String get roomCloseConfirmTitle => 'Close this room?';

  @override
  String get roomCloseConfirmBody =>
      'Everyone will be disconnected and the room will no longer appear in discovery.';

  @override
  String get roomLeaveRoom => 'Leave room';

  @override
  String get roomDropToLeave => 'Drop to leave';

  @override
  String get roomLeaveConfirmTitle => 'Leave this room?';

  @override
  String get roomLeaveConfirmBody =>
      'Your seat will be released. You can join the room again later.';

  @override
  String get roomLeaveAudienceConfirmBody =>
      'You can join the room again later.';

  @override
  String get gameRequestTitle => 'Game request';

  @override
  String gameRequestBody(String name, String game) {
    return '$name wants to play $game.';
  }

  @override
  String get gameRequestAccept => 'Accept';

  @override
  String get gameRequestDecline => 'Decline';

  @override
  String get roomChatHint => 'Say something...';

  @override
  String get giftSendTitle => 'Send a gift';

  @override
  String get giftRecipient => 'Send to';

  @override
  String get giftNoRecipients => 'There is nobody else in the room yet.';

  @override
  String giftPrice(int amount) {
    return '$amount Gold';
  }

  @override
  String giftSent(String name) {
    return 'Gift sent to $name';
  }

  @override
  String get giftFailed =>
      'The gift could not be sent. Check your Gold balance and try again.';

  @override
  String giftLive(String sender, String gift, String recipient) {
    return '$sender sent $gift to $recipient';
  }

  @override
  String notificationGiftReceived(String name) {
    return '$name sent you a gift';
  }

  @override
  String get roomSystemSender => 'System';

  @override
  String get roomDescription => 'Room introduction';

  @override
  String get roomChooseImage => 'Room image';

  @override
  String get roomChooseBackground => 'Background';

  @override
  String get roomBackgroundPresets => 'Choose a room background';

  @override
  String get roomBackgroundMidnight => 'Midnight lounge';

  @override
  String get roomBackgroundCelestial => 'Celestial sky';

  @override
  String get roomBackgroundGarden => 'Neon garden';

  @override
  String get roomBackgroundUploadOwn => 'Upload my own image';

  @override
  String get roomImageSelected => 'Selected';

  @override
  String get roomMakeModerator => 'Make moderator';

  @override
  String get roomRemoveModerator => 'Remove moderator';

  @override
  String get roomInvitationPopupTitle => 'Room invitation';

  @override
  String roomInvitationPopupBody(String name, String room) {
    return '$name invited you to join $room';
  }

  @override
  String get roomInvitationDecline => 'Decline';

  @override
  String get roomInvitationJoin => 'Join room';

  @override
  String walletGiftSent(String emoji, String gift, String name) {
    return 'Sent $emoji $gift to $name';
  }

  @override
  String walletGiftReceived(String emoji, String gift, String name) {
    return 'Received $emoji $gift from $name';
  }

  @override
  String roomGiftAnnouncement(
    String sender,
    String emoji,
    String gift,
    String recipient,
  ) {
    return '$sender sent $emoji $gift to $recipient';
  }

  @override
  String get roomControlMic => 'Mic';

  @override
  String get roomControlSound => 'Sound';

  @override
  String get roomControlEffects => 'Effects';

  @override
  String get roomEffectsTitle => 'Send a room effect';

  @override
  String get roomEffectConfetti => 'Confetti';

  @override
  String get roomEffectHearts => 'Hearts';

  @override
  String get roomEffectStars => 'Stars';

  @override
  String get roomEffectFireworks => 'Fireworks';

  @override
  String get roomEffectAurora => 'Aurora ribbons';

  @override
  String get roomEffectBubbles => 'Bubbles';

  @override
  String get roomEffectComets => 'Comets';

  @override
  String get roomEffectSpotlight => 'Spotlights';

  @override
  String get roomEffectPetals => 'Petals';

  @override
  String roomEffectAnnouncement(String sender, String emoji) {
    return '$sender sent a room effect $emoji';
  }

  @override
  String roomLevelTitle(int level) {
    return 'Room level $level';
  }

  @override
  String roomLevelProgress(int gold, int level) {
    return '$gold more Gold to level $level';
  }

  @override
  String get roomLevelMax => 'This room is at the highest level';

  @override
  String get roomLevelHelp =>
      'The room levels up when people send gifts to each other in it.';

  @override
  String get roomMention => 'Mention';

  @override
  String roomCardGiftCount(int count) {
    return '$count gifts';
  }

  @override
  String get roomSeatReserved => 'Reserved';

  @override
  String roomSeatReservedFor(String name) {
    return 'Reserved for $name';
  }

  @override
  String get roomLeaveSeatKeepBody =>
      'You can leave it open for anyone, or lock it so it stays reserved for you.';

  @override
  String get roomLeaveSeatOpen => 'Leave it open';

  @override
  String get roomLeaveSeatReserve => 'Reserve for me';

  @override
  String get roomEffectSettings => 'Effect settings';

  @override
  String get roomEffectGifts => 'Gift effects';

  @override
  String get roomEffectSounds => 'Gift sounds';

  @override
  String get roomEffectEntrances => 'Entrance effects';

  @override
  String get roomEffectBanners => 'Gift banners';

  @override
  String get roomEffectMusic => 'Room music sound';

  @override
  String get roomEffectSettingsHelp =>
      'These only change what you see and hear.';

  @override
  String get roomToolsTitle => 'Room tools';

  @override
  String roomBannerGift(String gift, String recipient) {
    return 'sent $gift to $recipient';
  }

  @override
  String get roomBannerEffect => 'lit up the room';

  @override
  String get roomControlGame => 'Game';

  @override
  String get roomControlMore => 'More';

  @override
  String get roomRewardReady => 'Ready';

  @override
  String roomRewardClaimed(int amount) {
    return '+$amount Gold claimed';
  }

  @override
  String get roomLiveBadge => 'LIVE';

  @override
  String roomGamePlaying(int count) {
    return 'Live · $count playing';
  }

  @override
  String get roomActiveGamesTitle => 'Live games in this room';

  @override
  String roomGameLobby(int count, int capacity) {
    return 'Lobby · $count/$capacity players';
  }

  @override
  String get roomGameJoin => 'Join';

  @override
  String get roomGameWatch => 'Watch';

  @override
  String get roomGameContinue => 'Continue';

  @override
  String get roomGameSpectating => 'Watching this game';

  @override
  String get roomGameJoinFailed =>
      'Could not join. The lobby may have filled or the game has started.';

  @override
  String get gamesTitle => 'Games';

  @override
  String get filterAll => 'All';

  @override
  String get filterPopular => 'Popular';

  @override
  String get filterNew => 'New';

  @override
  String get filterBoard => 'Board';

  @override
  String get filterParty => 'Party';

  @override
  String get filterAction => 'Action';

  @override
  String get gameCategoryBoard => 'Board';

  @override
  String get gameCategoryCard => 'Card';

  @override
  String get gameCategoryParty => 'Party';

  @override
  String get gameCategoryPuzzle => 'Puzzle';

  @override
  String get gameCategoryAction => 'Action';

  @override
  String get gamesEmptyTitle => 'Nothing here yet';

  @override
  String get gamesEmptyBody => 'No games match this filter.';

  @override
  String get gameNotBuiltTitle => 'Not built yet';

  @override
  String get gameNotBuiltBody =>
      'This is the UI shell. The game itself needs a rules engine and a server that owns the match state.';

  @override
  String get gameSyncTurnBased => 'Planned: turn-based sync';

  @override
  String get gameSyncRealtime => 'Planned: realtime sync';

  @override
  String get gameChooseRoom => 'Choose a room to play in';

  @override
  String get gameNoRooms => 'No live rooms are available. Create a room first.';

  @override
  String get gameJoiningRoom => 'Joining room…';

  @override
  String get truthDareTitle => 'Truth or Dare';

  @override
  String get truthDareNoGame =>
      'No Truth or Dare game is running in this room.';

  @override
  String get truthDareCreate => 'Create game';

  @override
  String get truthDareLobbyTitle => 'Game lobby';

  @override
  String get truthDareLobbyBody =>
      'At least two people must be seated before the host starts.';

  @override
  String get truthDareStart => 'Start game';

  @override
  String get truthDareWaitHost => 'Waiting for the room host…';

  @override
  String get truthDareYourChoice => 'It’s your turn. Choose Truth or Dare.';

  @override
  String get truthDareWaitingChoice =>
      'Waiting for the current player to choose…';

  @override
  String get truthDareTruth => 'Truth';

  @override
  String get truthDareDare => 'Dare';

  @override
  String get truthDareNext => 'Next turn';

  @override
  String get spyTitle => 'Who’s the Spy?';

  @override
  String get spyNoGame => 'No spy round is running yet.';

  @override
  String get spyCreate => 'Create round';

  @override
  String get spyWaitHost => 'Waiting for the room host…';

  @override
  String get spyLobbyTitle => 'Ready to investigate?';

  @override
  String get spyLobbyBody =>
      'Seat at least three players. Everyone gets the same word except the spy.';

  @override
  String get spyStart => 'Assign roles';

  @override
  String get spyYouAreSpy => 'You are the spy';

  @override
  String get spyYourWord => 'Your secret word';

  @override
  String get spyBlendIn =>
      'Listen carefully, blend in, and avoid being discovered.';

  @override
  String get spyGiveClues =>
      'Give clues without saying the word. Find the spy together.';

  @override
  String get spyReveal => 'Reveal the spy';

  @override
  String spyRevealed(String name) {
    return 'The spy was $name';
  }

  @override
  String get spyRoundFinished =>
      'Round finished. The host can return and create another round.';

  @override
  String get truthDareEnd => 'End game';

  @override
  String get truthDareOpen => 'Open game';

  @override
  String get truthDareRoomOnlyTitle => 'Play inside a room';

  @override
  String get truthDareRoomOnlyBody =>
      'Join a room, take a seat, then tap the game button in the room header.';

  @override
  String truthDareTurn(int number) {
    return 'Turn $number';
  }

  @override
  String get createTitle => 'Create';

  @override
  String get createRoomTitle => 'Create a Room';

  @override
  String get createRoomSubtitle =>
      'Start a voice room and\ninvite your friends';

  @override
  String get createRoomCta => 'Create Room';

  @override
  String get createRoomName => 'Room name';

  @override
  String get createRoomNameHint => 'Give your room a name';

  @override
  String get createRoomLanguage => 'Room language';

  @override
  String get createRoomTopic => 'Topic';

  @override
  String get createRoomTopicChatting => 'Chatting';

  @override
  String get createRoomTopicGaming => 'Gaming';

  @override
  String get createRoomTopicMusic => 'Music';

  @override
  String get createRoomTopicParty => 'Party';

  @override
  String get createRoomSubmit => 'Open Room';

  @override
  String get createRoomNameRequired => 'Enter a room name';

  @override
  String get createRoomNameShort => 'Use at least 2 characters';

  @override
  String get goLiveTitle => 'Go Live';

  @override
  String get goLiveSubtitle => 'Share your moments\nwith everyone';

  @override
  String get goLiveCta => 'Go Live';

  @override
  String get messagesTitle => 'Messages';

  @override
  String get messagesNewChat => 'New message';

  @override
  String get messagesSearchHint => 'Search conversations';

  @override
  String get messagesEmpty => 'No messages yet. Start a new conversation.';

  @override
  String get messagesDiscoverEmpty =>
      'No conversations yet. Meet someone new below.';

  @override
  String get messagesSearchEmpty => 'No matching conversations.';

  @override
  String get messagesVoiceNote => 'Voice message';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePersonalTitle => 'My profile';

  @override
  String get profileOpenDetails => 'View profile';

  @override
  String get profileMyMoments => 'My Moments';

  @override
  String get profileNameTooShort => 'Enter at least 2 characters.';

  @override
  String get profileFollowing => 'Following';

  @override
  String get profileVisitors => 'Profile visitors';

  @override
  String get profileNoVisitors => 'No one has viewed your profile yet.';

  @override
  String get profileWatchGame => 'Watch game';

  @override
  String get profileWatchUnavailable =>
      'This game is unavailable to watch right now.';

  @override
  String get profileFollowers => 'Followers';

  @override
  String get profileFriends => 'Friends';

  @override
  String get profileCoinBalance => 'Gold balance';

  @override
  String get profileTopUp => 'Top Up';

  @override
  String get walletTitle => 'Gold wallet';

  @override
  String get walletHistory => 'Transaction history';

  @override
  String get walletEmpty => 'No Gold transactions yet.';

  @override
  String get walletPurchasesLater =>
      'Gold purchases will be enabled after secure Apple and Google receipt verification is connected.';

  @override
  String get profileWallet => 'Wallet';

  @override
  String get profileBackpack => 'Backpack';

  @override
  String get profileAchievements => 'Achievements';

  @override
  String get profileHelp => 'Help & Support';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileNotDesignedNote =>
      'This screen was not in the mockup — layout is a proposal.';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileChangePhoto => 'Change profile photo';

  @override
  String get profilePhotoUpdated => 'Profile photo updated.';

  @override
  String get profilePhotoFailed =>
      'Couldn’t upload that photo. Choose a JPG or PNG up to 24 MB.';

  @override
  String get profileChangeBanner => 'Change profile banner';

  @override
  String get profileBannerUpdated => 'Profile banner updated.';

  @override
  String get profileBannerFailed =>
      'Couldn’t upload that banner. Choose a JPG or PNG up to 24 MB.';

  @override
  String get profileUsePhoto => 'Use this photo';

  @override
  String get profileBio => 'Bio';

  @override
  String get profileBioHint => 'Tell people a little about yourself';

  @override
  String get profileSave => 'Save changes';

  @override
  String get profileMessagePrivacy => 'Who can message me';

  @override
  String get profilePrivacyEveryone => 'Everyone';

  @override
  String get profilePrivacyFollowers => 'Followers';

  @override
  String get profilePrivacyNobody => 'Nobody';

  @override
  String get profileFollow => 'Follow';

  @override
  String get profileUnfollow => 'Unfollow';

  @override
  String get profileMessage => 'Message';

  @override
  String get profileBlock => 'Block user';

  @override
  String get profileUnblock => 'Unblock user';

  @override
  String get privacySafetyTitle => 'Privacy & safety';

  @override
  String get privacyMessagesDescription =>
      'Choose who can start a direct conversation with you.';

  @override
  String get privacyBlockedAccounts => 'Blocked accounts';

  @override
  String get privacyBlockedDescription =>
      'Blocked people cannot view your profile, message you, follow you, or send invitations.';

  @override
  String get privacyNoBlockedAccounts => 'You haven\'t blocked anyone';

  @override
  String privacyUnblockTitle(String name) {
    return 'Unblock $name?';
  }

  @override
  String get privacyUnblockBody =>
      'They will be able to find and contact you again based on your privacy settings.';

  @override
  String get profileActionFailed => 'Couldn\'t do that. Please try again.';

  @override
  String get profileMessagesClosed =>
      'This user isn\'t accepting your messages.';

  @override
  String profileBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get profileBlockBody =>
      'You\'ll be removed from each other\'s friends, followers and connections, and they won\'t be able to contact you.';

  @override
  String get profileShowMore => 'Show more';

  @override
  String socialRemoveFriendTitle(String name) {
    return 'Remove $name from friends?';
  }

  @override
  String get socialRemoveFriendBody =>
      'To be friends again, you\'ll need to send a new request.';

  @override
  String get profileReport => 'Report user';

  @override
  String get profileReportReason => 'Reason';

  @override
  String get profileReportDetails => 'Additional details';

  @override
  String get profileReportSent => 'Report sent to the moderation team.';

  @override
  String get profileReportHarassment => 'Harassment';

  @override
  String get profileReportSpam => 'Spam';

  @override
  String get profileReportImpersonation => 'Impersonation';

  @override
  String get profileReportInappropriate => 'Inappropriate content';

  @override
  String get profileReportOther => 'Other';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get socialTitle => 'Friends & social';

  @override
  String get socialFriends => 'Friends';

  @override
  String get socialRequests => 'Requests';

  @override
  String get socialInvitations => 'Room invites';

  @override
  String get socialAccept => 'Accept';

  @override
  String get socialDecline => 'Decline';

  @override
  String get socialAddFriend => 'Add friend';

  @override
  String get socialFindPeopleHint => 'Name or 6-digit user ID';

  @override
  String get socialFindPeopleHelp =>
      'Search for someone by name or their 6-digit ID to send a friend request.';

  @override
  String get socialNoPeople => 'No people found. Try another name or ID.';

  @override
  String get socialRequested => 'Requested';

  @override
  String get socialRequestUnavailable =>
      'Could not send the request. You may already be connected.';

  @override
  String get socialRequestSent => 'Friend request sent.';

  @override
  String get socialRequestPending => 'Request pending';

  @override
  String get socialRequestReceived => 'Request received';

  @override
  String get socialAlreadyFriends => 'Friends';

  @override
  String get socialRemoveFriend => 'Remove friend';

  @override
  String get socialRemoveFollower => 'Remove follower';

  @override
  String get socialUnfollow => 'Unfollow';

  @override
  String get roomJoinRequestPending => 'Request pending';

  @override
  String get roomJoinRequestSent => 'Request sent to room admins';

  @override
  String get roomJoinRequests => 'Membership requests';

  @override
  String get roomNoJoinRequests => 'No pending requests';

  @override
  String get photoCropTitle => 'Crop photo';

  @override
  String get photoCropHint => 'Drag to position and pinch to zoom';

  @override
  String get photoCropZoom => 'Zoom';

  @override
  String get socialInvite => 'Invite friends';

  @override
  String get roomInviteTitle => 'Invite to room';

  @override
  String get roomInviteSearchHint => 'Search by name or ID';

  @override
  String get roomInviteSearchShort => 'Type at least 2 characters to search.';

  @override
  String get roomInviteSearchResults => 'Search results';

  @override
  String get roomInviteNoFriends =>
      'No friends to invite here. Search for someone by name or ID.';

  @override
  String get roomInviteNoResults => 'No people found.';

  @override
  String get roomInviteLoadError => 'Could not load friends.';

  @override
  String get roomInviteSearchError => 'Could not search people. Try again.';

  @override
  String get roomInviteAction => 'Invite';

  @override
  String get roomInviteSent => 'Invited';

  @override
  String get roomInviteSendError =>
      'Could not send the invitation. This person may be unavailable.';

  @override
  String get roomInviteLoadingFriends => 'Loading friends…';

  @override
  String get roomInviteSearching => 'Searching…';

  @override
  String get socialInvited => 'Room invitation sent.';

  @override
  String get socialEmptyFriends => 'No friends yet.';

  @override
  String get socialEmptyRequests => 'No pending friend requests.';

  @override
  String get friendRequestPopupTitle => 'Friend request';

  @override
  String friendRequestPopupBody(String name) {
    return '$name wants to add you as a friend.';
  }

  @override
  String get friendRequestPopupLater => 'Later';

  @override
  String get friendRequestPopupDecline => 'Decline';

  @override
  String get friendRequestPopupAccept => 'Accept';

  @override
  String get friendRequestPopupUnavailable =>
      'Could not answer the friend request. Please try again.';

  @override
  String get socialEmptyInvites => 'No pending room invitations.';

  @override
  String get socialJoinRoom => 'Join room';

  @override
  String get roomsTitle => 'Rooms';

  @override
  String get roomsMine => 'My Room';

  @override
  String get roomsMemberships => 'Memberships';

  @override
  String get roomsFollowing => 'Memberships';

  @override
  String get roomsFollowingEmpty =>
      'Rooms appear here when your membership is approved.';

  @override
  String get roomsRecent => 'Recent';

  @override
  String get roomsRecentEmpty => 'Rooms you enter will appear here.';

  @override
  String get roomsLiked => 'Liked rooms';

  @override
  String get roomsLikedEmpty => 'Tap a room’s heart to find it here.';

  @override
  String get roomsLiveEmpty => 'No live rooms right now.';

  @override
  String get roomsBrowseCountries => 'Browse by country';

  @override
  String get roomsExplore => 'Explore';

  @override
  String get roomsCountry => 'Country';

  @override
  String get roomsRecommended => 'Recommended';

  @override
  String get roomsPk => 'PK';

  @override
  String get roomsGames => 'Games';

  @override
  String get roomsLive => 'Live';

  @override
  String get roomsMyGroups => 'My rooms';

  @override
  String get roomsJoined => 'Joined rooms';

  @override
  String get roomsMineEmpty => 'No rooms here yet. Explore rooms to join one.';

  @override
  String get roomsExploreAction => 'Explore rooms';

  @override
  String get roomsExploreEmpty => 'No rooms match this filter yet.';

  @override
  String get roomsChooseCountry => 'Choose a country';

  @override
  String get roomsSearchCountries => 'Search countries';

  @override
  String get roomsNoCountries => 'No countries found.';

  @override
  String roomsCountryCount(int count) {
    return 'Rooms: $count';
  }

  @override
  String get roomsCountLabel => 'Rooms';

  @override
  String get roomsCountryEmpty => 'No rooms in this country yet.';

  @override
  String get roomsCountrySelect => 'Select a country to explore rooms';

  @override
  String get roomsFeatured => 'Featured rooms';

  @override
  String get roomsBrowseFeatured => 'Discover live rooms';

  @override
  String get roomsCountryOptional => 'Room country (optional)';

  @override
  String get roomsClearCountry => 'Clear country';

  @override
  String get authCountry => 'Your country';

  @override
  String get authCountryRequired => 'Choose your country to continue.';

  @override
  String get languagePickerTitle => 'Language';

  @override
  String get languageSystemDefault => 'System default';

  @override
  String get authWelcomeTitle => 'Welcome back';

  @override
  String get authWelcomeSubtitle => 'Sign in to get back to your rooms';

  @override
  String get authSignUpTitle => 'Create your account';

  @override
  String get authSignUpSubtitle => 'Join the rooms, play the games';

  @override
  String get authUsername => 'Username';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authSignUp => 'Create Account';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authSignUpLink => 'Sign up';

  @override
  String get authSignInLink => 'Sign in';

  @override
  String get authSignOut => 'Sign out';

  @override
  String get authTermsAgree =>
      'I agree to the Terms of Service and Privacy Policy';

  @override
  String get authResetTitle => 'Reset password';

  @override
  String get authResetBody =>
      'Enter the email you signed up with and we\'ll send you a link to set a new password.';

  @override
  String get authResetSend => 'Send reset link';

  @override
  String get authResetSentTitle => 'Check your email';

  @override
  String authResetSentBody(String email) {
    return 'We sent a reset link to $email';
  }

  @override
  String get authResetBackToSignIn => 'Back to sign in';

  @override
  String get valUsernameRequired => 'Choose a username';

  @override
  String get valUsernameShort => 'At least 3 characters';

  @override
  String get valEmailRequired => 'Enter your email';

  @override
  String get valEmailInvalid => 'That doesn\'t look like an email address';

  @override
  String get valPasswordRequired => 'Enter your password';

  @override
  String get valPasswordShort => 'At least 8 characters';

  @override
  String get valPasswordMismatch => 'Passwords don\'t match';

  @override
  String get valTermsRequired => 'Please accept the terms to continue';

  @override
  String get errorNetwork =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get errorTimeout => 'The server took too long to respond. Try again.';

  @override
  String get errorTooManyRequests =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';

  @override
  String roomWelcomeTitle(String name) {
    return 'Welcome to $name';
  }

  @override
  String get roomWelcomeContinue => 'Enter room';

  @override
  String get roomInformation => 'Room information';

  @override
  String get roomInformationClose => 'Close';

  @override
  String get roomNoDescription => 'Welcome to the room.';

  @override
  String get roomImageUploading => 'Uploading room image…';

  @override
  String get roomImageUpdated => 'Room image updated.';

  @override
  String get roomImageUploadFailed =>
      'Couldn’t upload that image. Choose a JPG or PNG up to 24 MB.';

  @override
  String get achievementsIntro => 'Play, host, and connect to earn badges.';

  @override
  String get achievementsEarned => 'Earned';

  @override
  String achievementsProgress(int progress, int target) {
    return '$progress of $target';
  }

  @override
  String get achievementsLoadFailed => 'Couldn’t load achievements. Try again.';

  @override
  String get achievementFirstGame => 'First game';

  @override
  String get achievementFirstGameHint => 'Finish a game with friends.';

  @override
  String get achievementFiveGames => 'Game regular';

  @override
  String get achievementFiveGamesHint => 'Finish five games.';

  @override
  String get achievementFirstRoom => 'First host';

  @override
  String get achievementFirstRoomHint => 'Create your first room.';

  @override
  String get achievementThreeRooms => 'Room maker';

  @override
  String get achievementThreeRoomsHint => 'Create three rooms.';

  @override
  String get achievementFirstFriend => 'First friend';

  @override
  String get achievementFirstFriendHint => 'Make a friend.';

  @override
  String get achievementFiveFriends => 'Circle of friends';

  @override
  String get achievementFiveFriendsHint => 'Make five friends.';

  @override
  String get roomShareLink => 'Share room link';

  @override
  String get roomLinkCopied => 'Room link copied. Send it to a friend!';

  @override
  String get roomLinkLoading => 'Opening room…';

  @override
  String get roomLinkUnavailable => 'This room is no longer available.';

  @override
  String get roomLinkRetry => 'Try again';

  @override
  String get homeFindFriends => 'Find friends';

  @override
  String get homeYourFriends => 'Your friends';

  @override
  String get homeOtherPeople => 'Other people';

  @override
  String get homeOtherPeopleEmpty => 'No new people to suggest right now.';

  @override
  String get homeFriendJoin => 'Join';

  @override
  String homeFriendLevel(int level) {
    return 'Lv. $level';
  }

  @override
  String get profileDetails => 'Details';

  @override
  String profileIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get profileIdCopied => 'ID copied';

  @override
  String profileMemberSince(int year) {
    return 'Member since $year';
  }

  @override
  String get profileAboutTab => 'About';

  @override
  String profileMomentsTab(int count) {
    return 'Moments ($count)';
  }

  @override
  String get profileChatRooms => 'Chat rooms';

  @override
  String get profileNoRooms => 'No joined rooms yet.';

  @override
  String get profileGameStats => 'Game stats';

  @override
  String get profileNoGames => 'No finished games yet.';

  @override
  String profileMatches(int count) {
    return '$count matches';
  }

  @override
  String get profileGiftsReceived => 'Gifts received';

  @override
  String get profileNoGifts => 'No gifts received yet.';

  @override
  String get profileNoMoments => 'No moments yet.';

  @override
  String get profileRelationships => 'Relationships';

  @override
  String get relationshipDating => 'In a relationship';

  @override
  String get relationshipEngaged => 'Engaged';

  @override
  String get relationshipMarried => 'Married';

  @override
  String get relationshipBrotherhood => 'Brotherhood';

  @override
  String get relationshipRequest => 'Request a connection';

  @override
  String get relationshipRequestTitle => 'Choose a relationship';

  @override
  String get relationshipPendingOutgoing => 'Waiting for acceptance';

  @override
  String get relationshipPendingIncoming => 'Needs your answer';

  @override
  String get relationshipChangeOutgoing => 'Change request sent';

  @override
  String get relationshipChangeIncoming => 'Change needs your answer';

  @override
  String get relationshipAccept => 'Accept';

  @override
  String get relationshipDecline => 'Decline';

  @override
  String get relationshipCancel => 'Cancel request';

  @override
  String get relationshipChange => 'Change type';

  @override
  String get relationshipEnd => 'End connection';

  @override
  String get relationshipEndConfirm => 'End this connection?';

  @override
  String get relationshipUnavailable =>
      'Could not update the relationship. Please try again.';

  @override
  String get relationshipNoConnections => 'No connections yet.';

  @override
  String get relationshipPopupTitle => 'Relationship request';

  @override
  String relationshipPopupRequestBody(String name, String type) {
    return '$name wants to connect with you as $type.';
  }

  @override
  String relationshipPopupChangeBody(String name, String type) {
    return '$name wants to change your connection to $type.';
  }

  @override
  String get relationshipPopupLater => 'Later';

  @override
  String notificationRelationshipRequest(String name) {
    return '$name sent you a relationship request';
  }

  @override
  String notificationRelationshipChange(String name) {
    return '$name requested a relationship change';
  }

  @override
  String notificationRelationshipAccepted(String name) {
    return '$name accepted your relationship';
  }

  @override
  String notificationRelationshipDeclined(String name) {
    return '$name declined your request';
  }

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceLight => 'Light mode';

  @override
  String get appearanceDark => 'Dark mode';

  @override
  String get appearanceSystem => 'Follow device settings';

  @override
  String get entranceTitle => 'Room entrances';

  @override
  String get entranceHint =>
      'Choose what everyone sees when you enter a room. Tap a style to preview it. Off hides your own entrance.';

  @override
  String get entranceNova => 'Nova';

  @override
  String get entranceRoyal => 'Royal';

  @override
  String get entrancePulse => 'Pulse';

  @override
  String get entranceOff => 'Off';

  @override
  String get entranceYou => 'You';

  @override
  String get entranceJoined => 'Joined the room';

  @override
  String get roomChatFilterTitle => 'Show messages';

  @override
  String get roomChatFilterAll => 'All messages';

  @override
  String get roomChatFilterMe => 'My messages';

  @override
  String get roomChatFilterGifts => 'Gifts';

  @override
  String get roomChatFilterActivity => 'Room activity';

  @override
  String get roomChatFilterPerson => 'One person';

  @override
  String get roomChatFilterEmpty => 'No messages in this view yet.';

  @override
  String get roomProfileViewFull => 'View full profile';

  @override
  String get roomSeatCount => 'Number of seats';

  @override
  String roomSeatCountOption(int count) {
    return '$count seats';
  }

  @override
  String get roomSeatCountHint =>
      'Choosing fewer seats moves people in removed seats to the audience. They stay in the room.';

  @override
  String get roomKickInstant => 'Remove now · can return immediately';

  @override
  String get roomKickHour => 'Remove for 1 hour';

  @override
  String get roomKickDay => 'Remove for 24 hours';

  @override
  String get roomKickDuration => 'Choose removal duration';

  @override
  String get roomYouWereRemoved => 'You were removed from this room.';

  @override
  String get roomGamesManagersOnly =>
      'The owner or a moderator chooses the game. You can join or watch a game here once it opens.';

  @override
  String get roomInviteMembership => 'Invite to room membership';

  @override
  String get roomMembershipInviteSent => 'Membership invitation sent';

  @override
  String get roomMembershipInviteTitle => 'Room membership invitation';

  @override
  String roomMembershipInviteBody(String name, String room) {
    return '$name invites you to become a member of $room. Your membership stays when you leave the room.';
  }

  @override
  String roomActivityFavorite(String name, String room) {
    return '$name liked $room 💗';
  }

  @override
  String roomActivityMembershipRequested(String name, String room) {
    return '$name requested membership in $room';
  }

  @override
  String roomActivityMembershipInvited(String name, String target) {
    return '$name invited $target to become a room member';
  }

  @override
  String roomActivityMembershipAccepted(String name, String room) {
    return '$name is now a member of $room';
  }

  @override
  String roomMembershipDeclined(String name, String room) {
    return '$name declined the membership request for $room';
  }

  @override
  String notificationRelationshipEnded(String name) {
    return '$name ended your connection';
  }

  @override
  String get roomLeaveSeatConfirmTitle => 'Leave this seat?';

  @override
  String get roomLeaveSeatConfirmBody =>
      'You will move to the audience. You will stay in the room and keep your membership.';

  @override
  String get roomLockMicrophone => 'Lock seat microphone';

  @override
  String get roomUnlockMicrophone => 'Unlock seat microphone';

  @override
  String get roomMicrophoneLocked => 'Mic locked';

  @override
  String get roomMicrophoneLockedBody =>
      'A room manager has locked your microphone.';

  @override
  String get roomTakeSeatForMic => 'Take a seat before using your microphone.';

  @override
  String get roomCopyId => 'Copy room ID';

  @override
  String get roomIdCopied => 'Room ID copied';

  @override
  String get roomJoinRequestDeclined => 'Membership request declined';

  @override
  String get roomJoinRequestDeclinedBody =>
      'The room managers declined your request. You can send a new request.';

  @override
  String get roomJoinRequestAccepted => 'Membership accepted';

  @override
  String get roomMembershipStatus => 'Your membership status';

  @override
  String get roomRequestMembership => 'Request membership';

  @override
  String get giftRecipientSelf => 'Myself';

  @override
  String get giftInsufficientGold => 'Not enough Gold for this gift.';

  @override
  String get giftSelfChargeNotice =>
      'A gift to yourself deducts its Gold value and credits it back. Your final balance stays unchanged.';

  @override
  String get dailyTitle => 'Daily missions';

  @override
  String get dailySubtitle => 'Play together. Earn something every day.';

  @override
  String get dailyCheckIn => 'Check in today';

  @override
  String get dailyPlayGame => 'Complete a game';

  @override
  String get dailyPlayThree => 'Daily game challenge';

  @override
  String get dailyClaim => 'Claim';

  @override
  String get dailyClaimed => 'Claimed';

  @override
  String get dailyInProgress => 'In progress';

  @override
  String get dailyStreak => 'Day streak';

  @override
  String get dailyReset => 'Next reset';

  @override
  String get dailyRewardClaimed => 'Gold added to your balance!';

  @override
  String get homeFriendsQuick => 'Friends';

  @override
  String get dailyLoginRewardTitle => 'Daily login reward';

  @override
  String dailyLoginRewardAdded(int gold) {
    final intl.NumberFormat goldNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String goldString = goldNumberFormat.format(gold);

    return '$goldString Gold added to your balance';
  }

  @override
  String dailyLoginRewardStreak(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String get dailyLoginRewardDone => 'Continue';

  @override
  String get dailyRules =>
      'Complete online games and take a turn to make progress. Daily missions reset together at 00:00 UTC.';

  @override
  String get dailyEmpty => 'New missions will appear here soon.';

  @override
  String get cosmeticsTitle => 'My collection';

  @override
  String get cosmeticsSubtitle => 'Frames earned through your adventures.';

  @override
  String get cosmeticsEquip => 'Use frame';

  @override
  String get cosmeticsEquipped => 'Equipped';

  @override
  String get cosmeticsRemove => 'Remove frame';

  @override
  String get cosmeticsLocked => 'Locked';

  @override
  String get cosmeticsCheckIns => 'Check-in days';

  @override
  String get cosmeticsGames => 'Completed games';

  @override
  String get cosmeticsFriends => 'Friends';

  @override
  String get cosmeticsEmpty => 'New collectibles are on the way.';

  @override
  String get cosmeticsSaved => 'Your avatar frame is updated.';

  @override
  String get groupNew => 'New group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupCreate => 'Create group';

  @override
  String get groupSelectFriends => 'Choose friends for your group';

  @override
  String get groupMembers => 'Members';

  @override
  String get groupOwner => 'Owner';

  @override
  String get groupRename => 'Rename group';

  @override
  String get groupAddMembers => 'Add friends';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get groupRemove => 'Remove member';

  @override
  String get groupLeaveConfirm =>
      'Leave this conversation? If you own the group, ownership passes to the earliest remaining member.';

  @override
  String get groupRemoveConfirm => 'Remove this member from the conversation?';

  @override
  String get groupUnavailable =>
      'This conversation is unavailable or you are no longer a member.';

  @override
  String get groupSendError =>
      'Message not sent. Your text is saved—please try again.';

  @override
  String get groupFriendsEmpty =>
      'Add friends first to start a group conversation.';

  @override
  String get groupAddedNotification => 'added you to a group';

  @override
  String get groupMessageNotification => 'sent a group message';

  @override
  String get engagementRetry => 'Try again';

  @override
  String get engagementSave => 'Save';

  @override
  String get engagementConfirm => 'Confirm';

  @override
  String get roomTypeTitle => 'Room experience';

  @override
  String get roomTypeNormal => 'Social room';

  @override
  String get roomTypeNormalBody => 'Chat, games and music with friends.';

  @override
  String get roomTypeWedding => 'Wedding';

  @override
  String get roomTypeWeddingBody =>
      'A rings theme, bride and groom seats, and space for guests.';

  @override
  String get roomTypeCinema => 'Cinema';

  @override
  String get roomTypeCinemaBody =>
      'Watch YouTube together with the screen above the audience.';

  @override
  String get roomWeddingTitle => 'Together, in the spotlight';

  @override
  String get roomWeddingGroom => 'Groom';

  @override
  String get roomWeddingBride => 'Bride';

  @override
  String get roomWeddingManage => 'Choose bride & groom';

  @override
  String get roomWeddingUnassigned => 'Not assigned';

  @override
  String get roomWeddingReserved =>
      'This seat is reserved for the assigned bride or groom.';

  @override
  String get roomWeddingHint =>
      'Room managers choose the couple. Each person takes their own seat when ready.';

  @override
  String get roomCinemaScreen => 'Now showing';

  @override
  String get roomCinemaEmpty =>
      'The screen is ready for your next watch party.';

  @override
  String get roomCinemaChoose => 'Choose a YouTube video';

  @override
  String get roomYoutubeSync => 'Sync with room';

  @override
  String get roomYoutubePlayback => 'Room playback';

  @override
  String get roomYoutubePlayHint =>
      'If playback does not start, tap Play on the video to join.';

  @override
  String get roomYoutubeSharedHint =>
      'Owner playback controls are shared with everyone in the room.';

  @override
  String get roomTypeCourtroom => 'Courtroom';

  @override
  String get roomTypeCourtroomBody =>
      'A judge, two lawyers, a defendant, a witness and audience seats.';

  @override
  String get roomCourtJudge => 'Judge';

  @override
  String get roomCourtLawyerOne => 'Claimant’s lawyer';

  @override
  String get roomCourtLawyerTwo => 'Defense lawyer';

  @override
  String get roomCourtDefendant => 'Defendant';

  @override
  String get roomCourtClaimant => 'Claimant';

  @override
  String get roomCourtWitness => 'Witness';

  @override
  String get roomCourtAudience => 'Audience';

  @override
  String get roomCourtManage => 'Assign courtroom roles';

  @override
  String get roomCourtUnassigned => 'Unassigned';

  @override
  String get roomCourtReserved =>
      'This seat is reserved for its assigned courtroom participant.';

  @override
  String get roomCourtRolesBody =>
      'Choose a different person in the room for each role. Participants take their own seats.';

  @override
  String get roomSettingsTabDetails => 'Details';

  @override
  String get roomSettingsTabLayout => 'Layout';

  @override
  String get roomSettingsTabAccess => 'Access';

  @override
  String get roomSettingsSaving => 'Saving…';

  @override
  String get roomSettingsLockHint => 'Prevent new visitors from entering.';

  @override
  String get roomSettingsNoPin => 'No PIN set';

  @override
  String get roomSettingsWorking => 'Applying change…';

  @override
  String get privacyOnlineTitle => 'Show online status';

  @override
  String get privacyOnlineHint =>
      'Let others see when you are online. When off, you appear offline on your profile and friends lists.';

  @override
  String get friendsFilterAll => 'All';

  @override
  String get friendsFilterEmpty => 'No friends match this filter';

  @override
  String get roomSeatReaction => 'React';

  @override
  String get roomReactionTakeSeat => 'Take a seat to use a seat reaction';

  @override
  String get roomCelebrationsTitle => 'Gifts & effects';

  @override
  String get roomBattleTitle => 'Team challenge';

  @override
  String get roomBattleTeamA => 'Team A';

  @override
  String get roomBattleTeamB => 'Team B';

  @override
  String get roomBattleStart => 'Start challenge';

  @override
  String get roomBattleStop => 'End challenge';

  @override
  String get roomBattleDuration => 'Duration';

  @override
  String get roomBattleHelp =>
      'Gifts to team members add their Gold value to the team score. Self-gifts do not count. Scores do not award or deduct extra Gold.';

  @override
  String get roomBattleSelectTeams =>
      'Choose 1–5 different people for each team.';

  @override
  String get roomBattleFinished => 'Challenge finished';

  @override
  String get roomBattleTie => 'Draw';

  @override
  String get roomBattleDuration1 => '1 minute';

  @override
  String get roomBattleDuration3 => '3 minutes';

  @override
  String get roomBattleDuration5 => '5 minutes';

  @override
  String get roomBattleDuration10 => '10 minutes';

  @override
  String get roomMusicUploadTitle => 'Upload song';

  @override
  String get roomMusicChooseFile => 'Choose audio or video';

  @override
  String get roomMusicUploadHint =>
      'MP3, M4A, AAC, OGG, WAV, MP4, MOV or WebM. Up to 24 MB. Video clips up to 20 minutes are converted to MP3.';

  @override
  String get roomMusicSongTitle => 'Song title';

  @override
  String get roomMusicArtist => 'Artist (optional)';

  @override
  String get roomMusicTitleRequired => 'Enter a song title';

  @override
  String get roomMusicUploadSize => 'Choose a file between 1 byte and 24 MB.';

  @override
  String get roomMusicUploadType => 'Choose a supported audio or video file.';

  @override
  String get roomMusicUploadFailed => 'Couldn’t upload this file. Try again.';

  @override
  String get roomMusicUploading => 'Uploading…';

  @override
  String get roomMusicUploadDenied =>
      'Only the room owner and moderators can upload music.';

  @override
  String get roomMusicUploadReady => 'Song added to the room playlist';

  @override
  String get roomMusicConversionQueued =>
      'Video added. Audio conversion will start shortly.';

  @override
  String get roomMusicConverting => 'Converting video to MP3…';

  @override
  String get roomMusicVideoNoAudio => 'This video has no audio track.';

  @override
  String get roomMusicVideoTooLong =>
      'Choose a video no longer than 20 minutes.';

  @override
  String get roomMusicConversionFailed =>
      'Couldn’t convert this video. Try another file.';

  @override
  String get roomMusicConversionUnavailable =>
      'Video conversion is temporarily unavailable. You can upload an audio file.';
}
