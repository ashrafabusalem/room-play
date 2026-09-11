// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
      'Two members join to play. The host starts the match; everyone else can watch.';

  @override
  String get poolTitle => '8 BALL';

  @override
  String get poolLocalMatch => 'Two players · One phone';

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
      'Millions of players are\nwaiting for you!';

  @override
  String get bannerPlayGamesCta => 'Start Now';

  @override
  String get bannerTournamentTitle => 'Weekend\nTournament';

  @override
  String get bannerTournamentSubtitle =>
      'Win Gold in Ludo and UNO\nall weekend long.';

  @override
  String get bannerTournamentCta => 'Join';

  @override
  String get bannerHostTitle => 'Host a Room\nEarn Rewards';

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
  String get roomRemoveMember => 'Remove from room';

  @override
  String get roomBanMember => 'Remove and ban';

  @override
  String get roomBannedUsers => 'Banned users';

  @override
  String get roomNoBannedUsers => 'No one is banned from this room.';

  @override
  String get roomUnban => 'Unban';

  @override
  String get roomSettingsTitle => 'Room settings';

  @override
  String get roomLockEntry => 'Lock room entry';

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
  String get roomLeaveConfirmTitle => 'Leave this room?';

  @override
  String get roomLeaveConfirmBody =>
      'Your seat will be released. You can join the room again later.';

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
  String get messagesVoiceNote => 'Voice message';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileFollowing => 'Following';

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
  String get profileUnfollow => 'Following';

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
  String get socialInvite => 'Invite friends';

  @override
  String get socialInvited => 'Room invitation sent.';

  @override
  String get socialEmptyFriends => 'No friends yet.';

  @override
  String get socialEmptyRequests => 'No pending friend requests.';

  @override
  String get socialEmptyInvites => 'No pending room invitations.';

  @override
  String get socialJoinRoom => 'Join room';

  @override
  String get roomsTitle => 'Rooms';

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
}
