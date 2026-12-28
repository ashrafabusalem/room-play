import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @roomLeaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm leaving the room. Check your connection and try again.'**
  String get roomLeaveFailed;

  /// No description provided for @momentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Moments'**
  String get momentsTitle;

  /// No description provided for @roomChatExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand chat'**
  String get roomChatExpand;

  /// No description provided for @roomChatCollapse.
  ///
  /// In en, this message translates to:
  /// **'Shrink chat'**
  String get roomChatCollapse;

  /// No description provided for @momentsExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get momentsExplore;

  /// No description provided for @momentsFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get momentsFollowing;

  /// No description provided for @momentsNew.
  ///
  /// In en, this message translates to:
  /// **'Share a moment'**
  String get momentsNew;

  /// No description provided for @momentsCaption.
  ///
  /// In en, this message translates to:
  /// **'What\'s happening?'**
  String get momentsCaption;

  /// No description provided for @momentsPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get momentsPublish;

  /// No description provided for @momentsAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get momentsAddPhoto;

  /// No description provided for @momentsRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get momentsRemovePhoto;

  /// No description provided for @momentsClosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get momentsClosePhoto;

  /// No description provided for @momentsPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 4 photos · JPG, PNG or WebP · 24 MB each · up to 6000 × 6000 pixels'**
  String get momentsPhotoHint;

  /// No description provided for @momentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No moments yet. Be the first to share!'**
  String get momentsEmpty;

  /// No description provided for @momentsFollowingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Follow people from their profiles to see their moments here.'**
  String get momentsFollowingEmpty;

  /// No description provided for @momentsError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete that. Check your connection and try again.'**
  String get momentsError;

  /// No description provided for @momentsMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get momentsMore;

  /// No description provided for @momentsComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get momentsComments;

  /// No description provided for @momentsCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment…'**
  String get momentsCommentHint;

  /// No description provided for @momentsReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get momentsReply;

  /// No description provided for @momentsCancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get momentsCancelReply;

  /// No description provided for @momentsReplyTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String momentsReplyTo(String name);

  /// No description provided for @momentsSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get momentsSend;

  /// No description provided for @momentsNoComments.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation.'**
  String get momentsNoComments;

  /// No description provided for @momentsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get momentsDelete;

  /// No description provided for @momentsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get momentsEdit;

  /// No description provided for @momentsSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get momentsSave;

  /// No description provided for @momentsEditHint.
  ///
  /// In en, this message translates to:
  /// **'Edit your post text. Your photos will stay as they are.'**
  String get momentsEditHint;

  /// No description provided for @momentsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this content?'**
  String get momentsDeleteConfirm;

  /// No description provided for @momentsReport.
  ///
  /// In en, this message translates to:
  /// **'Report post or comment'**
  String get momentsReport;

  /// No description provided for @momentsReportHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened. For a comment, include the author\'s name.'**
  String get momentsReportHint;

  /// No description provided for @momentsReportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent for review.'**
  String get momentsReportSent;

  /// No description provided for @momentsPhotoError.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG or WebP image up to 24 MB and 6000 × 6000 pixels.'**
  String get momentsPhotoError;

  /// No description provided for @momentsLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get momentsLike;

  /// No description provided for @momentsUnlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get momentsUnlike;

  /// No description provided for @momentsOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get momentsOptions;

  /// No description provided for @momentsDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard this draft?'**
  String get momentsDiscard;

  /// No description provided for @momentsKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get momentsKeep;

  /// No description provided for @momentsPublic.
  ///
  /// In en, this message translates to:
  /// **'Public posts are visible to the community. Do not share private information.'**
  String get momentsPublic;

  /// No description provided for @catalogSeatsHint.
  ///
  /// In en, this message translates to:
  /// **'This game needs seated players. Enter the room, take a seat, then tap Game.'**
  String get catalogSeatsHint;

  /// No description provided for @catalogIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick a game. Bring your room together.'**
  String get catalogIntro;

  /// No description provided for @catalogSearch.
  ///
  /// In en, this message translates to:
  /// **'Search games'**
  String get catalogSearch;

  /// No description provided for @catalogLocal.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get catalogLocal;

  /// No description provided for @catalogNoResults.
  ///
  /// In en, this message translates to:
  /// **'No games match your search.'**
  String get catalogNoResults;

  /// No description provided for @catalogTwo.
  ///
  /// In en, this message translates to:
  /// **'2 players'**
  String get catalogTwo;

  /// No description provided for @catalogTwoFour.
  ///
  /// In en, this message translates to:
  /// **'2–4 players'**
  String get catalogTwoFour;

  /// No description provided for @catalogThreePlus.
  ///
  /// In en, this message translates to:
  /// **'3+ seated players'**
  String get catalogThreePlus;

  /// No description provided for @catalogTwoPlus.
  ///
  /// In en, this message translates to:
  /// **'2+ seated players'**
  String get catalogTwoPlus;

  /// No description provided for @catalogPool.
  ///
  /// In en, this message translates to:
  /// **'Line up your shot, control the spin and clear the table.'**
  String get catalogPool;

  /// No description provided for @catalogLudo.
  ///
  /// In en, this message translates to:
  /// **'Race home, capture rivals and make every roll count.'**
  String get catalogLudo;

  /// No description provided for @catalogSpy.
  ///
  /// In en, this message translates to:
  /// **'One secret word. One hidden spy. Find out who is bluffing.'**
  String get catalogSpy;

  /// No description provided for @catalogTruth.
  ///
  /// In en, this message translates to:
  /// **'Take turns with revealing questions and playful challenges.'**
  String get catalogTruth;

  /// No description provided for @catalogCards.
  ///
  /// In en, this message translates to:
  /// **'Match colours, play wild cards and be first to empty your hand.'**
  String get catalogCards;

  /// No description provided for @catalogPending.
  ///
  /// In en, this message translates to:
  /// **'Not live yet'**
  String get catalogPending;

  /// No description provided for @catalogCreate.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get catalogCreate;

  /// No description provided for @catalogJoin.
  ///
  /// In en, this message translates to:
  /// **'Join game'**
  String get catalogJoin;

  /// No description provided for @catalogHostHint.
  ///
  /// In en, this message translates to:
  /// **'Choose your room, then create or resume its game lobby. Players join before you start.'**
  String get catalogHostHint;

  /// No description provided for @catalogJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a room to enter its game. The host opens the lobby; a match may not have started yet.'**
  String get catalogJoinHint;

  /// No description provided for @catalogNoHostRoom.
  ///
  /// In en, this message translates to:
  /// **'You don’t have an open room yet.'**
  String get catalogNoHostRoom;

  /// No description provided for @catalogNewRoom.
  ///
  /// In en, this message translates to:
  /// **'Create a room'**
  String get catalogNewRoom;

  /// No description provided for @catalogMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} people in room'**
  String catalogMembers(int count);

  /// No description provided for @cardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Color Clash'**
  String get cardsTitle;

  /// No description provided for @cardsLobby.
  ///
  /// In en, this message translates to:
  /// **'2–4 players · Private hands · First to empty their hand wins'**
  String get cardsLobby;

  /// No description provided for @cardsHand.
  ///
  /// In en, this message translates to:
  /// **'Your hand'**
  String get cardsHand;

  /// No description provided for @cardsDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw a card'**
  String get cardsDraw;

  /// No description provided for @cardsPass.
  ///
  /// In en, this message translates to:
  /// **'Keep card & pass'**
  String get cardsPass;

  /// No description provided for @cardsDeclare.
  ///
  /// In en, this message translates to:
  /// **'Call ONE! before playing your second-last card'**
  String get cardsDeclare;

  /// No description provided for @cardsChooseColor.
  ///
  /// In en, this message translates to:
  /// **'Choose the next colour'**
  String get cardsChooseColor;

  /// No description provided for @cardsRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get cardsRed;

  /// No description provided for @cardsGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get cardsGreen;

  /// No description provided for @cardsYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get cardsYellow;

  /// No description provided for @cardsBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get cardsBlue;

  /// No description provided for @cardsWild.
  ///
  /// In en, this message translates to:
  /// **'Wild'**
  String get cardsWild;

  /// No description provided for @cardsSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get cardsSkip;

  /// No description provided for @cardsReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get cardsReverse;

  /// No description provided for @cardsDrawTwo.
  ///
  /// In en, this message translates to:
  /// **'Draw two'**
  String get cardsDrawTwo;

  /// No description provided for @cardsDrawFour.
  ///
  /// In en, this message translates to:
  /// **'Wild draw four'**
  String get cardsDrawFour;

  /// No description provided for @cardsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} cards'**
  String cardsCount(int count);

  /// No description provided for @cardsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a highlighted card to play. Match colour or symbol.'**
  String get cardsHint;

  /// No description provided for @cardsRules.
  ///
  /// In en, this message translates to:
  /// **'Match the current colour or symbol. Wild cards choose a colour. Draw two and draw four make the next player draw and skip; penalties cannot stack. A wild draw four is legal only if you hold no card of the current colour. Reverse acts as skip with two players. Draw once, then play only that new card or pass. Enable ONE! before leaving yourself one card, or receive two penalty cards. First empty hand wins. These are Color Clash house rules, without challenges or match scoring.'**
  String get cardsRules;

  /// No description provided for @ludoGameEnded.
  ///
  /// In en, this message translates to:
  /// **'The host ended this game.'**
  String get ludoGameEnded;

  /// No description provided for @ludoTitle.
  ///
  /// In en, this message translates to:
  /// **'Ludo'**
  String get ludoTitle;

  /// No description provided for @ludoClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get ludoClose;

  /// No description provided for @ludoConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the game. Reconnect and retry.'**
  String get ludoConnectionError;

  /// No description provided for @ludoCreate.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get ludoCreate;

  /// No description provided for @ludoDiceValue.
  ///
  /// In en, this message translates to:
  /// **'Dice: {value}'**
  String ludoDiceValue(int value);

  /// No description provided for @ludoHomeCount.
  ///
  /// In en, this message translates to:
  /// **'{count}/4 home'**
  String ludoHomeCount(int count);

  /// No description provided for @ludoJoin.
  ///
  /// In en, this message translates to:
  /// **'Join as player'**
  String get ludoJoin;

  /// No description provided for @ludoLobbyBody.
  ///
  /// In en, this message translates to:
  /// **'Two to four members can join. The host starts the game; other members can watch.'**
  String get ludoLobbyBody;

  /// No description provided for @ludoLobbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ludo lobby'**
  String get ludoLobbyTitle;

  /// No description provided for @ludoLocalPractice.
  ///
  /// In en, this message translates to:
  /// **'Local game · Share this phone'**
  String get ludoLocalPractice;

  /// No description provided for @ludoMoveToken.
  ///
  /// In en, this message translates to:
  /// **'Move token {number}'**
  String ludoMoveToken(int number);

  /// No description provided for @ludoNewGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get ludoNewGame;

  /// No description provided for @ludoPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player {number}'**
  String ludoPlayer(int number);

  /// No description provided for @ludoPlayerCount.
  ///
  /// In en, this message translates to:
  /// **'{count} players'**
  String ludoPlayerCount(int count);

  /// No description provided for @ludoRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get ludoRetry;

  /// No description provided for @ludoRoll.
  ///
  /// In en, this message translates to:
  /// **'Roll dice'**
  String get ludoRoll;

  /// No description provided for @ludoRollHint.
  ///
  /// In en, this message translates to:
  /// **'Roll the dice to begin your turn.'**
  String get ludoRollHint;

  /// No description provided for @ludoRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get ludoRulesTitle;

  /// No description provided for @ludoRules.
  ///
  /// In en, this message translates to:
  /// **'Roll a six to bring a token out. Move clockwise, then enter your own home lane. Land on an opponent to send their token back to its yard. Star squares and starting squares are safe. An exact roll is required to finish. Bring all four tokens home to win.\n\nA six, capture or finished token grants an extra turn. Three consecutive sixes forfeit the turn. Tokens can share squares; this version has no blockades.'**
  String get ludoRules;

  /// No description provided for @ludoSpectating.
  ///
  /// In en, this message translates to:
  /// **'Watching the room game'**
  String get ludoSpectating;

  /// No description provided for @ludoStart.
  ///
  /// In en, this message translates to:
  /// **'Start game'**
  String get ludoStart;

  /// No description provided for @ludoTurn.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s turn'**
  String ludoTurn(String name);

  /// No description provided for @ludoWaitingHost.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host…'**
  String get ludoWaitingHost;

  /// No description provided for @ludoWinner.
  ///
  /// In en, this message translates to:
  /// **'{name} wins!'**
  String ludoWinner(String name);

  /// No description provided for @ludoChooseToken.
  ///
  /// In en, this message translates to:
  /// **'Choose a highlighted token.'**
  String get ludoChooseToken;

  /// No description provided for @ludoEndGame.
  ///
  /// In en, this message translates to:
  /// **'End game'**
  String get ludoEndGame;

  /// No description provided for @ludoEndConfirm.
  ///
  /// In en, this message translates to:
  /// **'End this game for everyone?'**
  String get ludoEndConfirm;

  /// No description provided for @ludoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get ludoConfirm;

  /// No description provided for @ludoCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ludoCancel;

  /// No description provided for @boardGameLobby.
  ///
  /// In en, this message translates to:
  /// **'Game lobby'**
  String get boardGameLobby;

  /// No description provided for @boardGameRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get boardGameRetry;

  /// No description provided for @boardGameCreate.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get boardGameCreate;

  /// No description provided for @boardGameJoin.
  ///
  /// In en, this message translates to:
  /// **'Join as player'**
  String get boardGameJoin;

  /// No description provided for @boardGameStart.
  ///
  /// In en, this message translates to:
  /// **'Start game'**
  String get boardGameStart;

  /// No description provided for @boardGameJoined.
  ///
  /// In en, this message translates to:
  /// **'You\'re in! Waiting for the host to start.'**
  String get boardGameJoined;

  /// No description provided for @boardGameWaitHost.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the room host to create a game.'**
  String get boardGameWaitHost;

  /// No description provided for @boardGameRoomMatch.
  ///
  /// In en, this message translates to:
  /// **'Room match'**
  String get boardGameRoomMatch;

  /// No description provided for @boardGameLocal.
  ///
  /// In en, this message translates to:
  /// **'Play on this phone'**
  String get boardGameLocal;

  /// No description provided for @boardGameSending.
  ///
  /// In en, this message translates to:
  /// **'Confirming your move…'**
  String get boardGameSending;

  /// No description provided for @boardGameConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted. Reconnecting…'**
  String get boardGameConnectionLost;

  /// No description provided for @boardGameActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Move not confirmed. Refreshing the game…'**
  String get boardGameActionFailed;

  /// No description provided for @boardGameWinner.
  ///
  /// In en, this message translates to:
  /// **'{name} wins!'**
  String boardGameWinner(String name);

  /// No description provided for @boardGameTurn.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s turn · Watching'**
  String boardGameTurn(String name);

  /// No description provided for @boardGameFinished.
  ///
  /// In en, this message translates to:
  /// **'Game ended'**
  String get boardGameFinished;

  /// No description provided for @boardGameEnd.
  ///
  /// In en, this message translates to:
  /// **'End game'**
  String get boardGameEnd;

  /// No description provided for @boardGameEndConfirm.
  ///
  /// In en, this message translates to:
  /// **'The current game will end for everyone. Continue?'**
  String get boardGameEndConfirm;

  /// No description provided for @boardGameConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get boardGameConfirm;

  /// No description provided for @boardGameCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get boardGameCancel;

  /// No description provided for @poolRoomLobbyHint.
  ///
  /// In en, this message translates to:
  /// **'Four players join for 2 vs 2. Slots 1 and 3 are Team 1; slots 2 and 4 are Team 2. The host starts when all four are ready.'**
  String get poolRoomLobbyHint;

  /// No description provided for @poolRoomSinglesHint.
  ///
  /// In en, this message translates to:
  /// **'Two players join for 1 vs 1. The host starts when both are ready.'**
  String get poolRoomSinglesHint;

  /// No description provided for @poolChooseFormat.
  ///
  /// In en, this message translates to:
  /// **'Choose match format'**
  String get poolChooseFormat;

  /// No description provided for @poolSinglesMatch.
  ///
  /// In en, this message translates to:
  /// **'1 vs 1 · Room match'**
  String get poolSinglesMatch;

  /// No description provided for @poolChangeFormat.
  ///
  /// In en, this message translates to:
  /// **'Change format'**
  String get poolChangeFormat;

  /// No description provided for @poolChangeFormatConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will close the current lobby. Players will need to join again. Continue?'**
  String get poolChangeFormatConfirm;

  /// No description provided for @poolTitle.
  ///
  /// In en, this message translates to:
  /// **'8 BALL'**
  String get poolTitle;

  /// No description provided for @poolLocalMatch.
  ///
  /// In en, this message translates to:
  /// **'Two players · One phone'**
  String get poolLocalMatch;

  /// No description provided for @poolDoublesMatch.
  ///
  /// In en, this message translates to:
  /// **'2 vs 2 · Room match'**
  String get poolDoublesMatch;

  /// No description provided for @poolTeam.
  ///
  /// In en, this message translates to:
  /// **'Team {number}'**
  String poolTeam(int number);

  /// No description provided for @poolTeamWinner.
  ///
  /// In en, this message translates to:
  /// **'Team {number} wins!'**
  String poolTeamWinner(int number);

  /// No description provided for @poolPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player {number}'**
  String poolPlayer(int number);

  /// No description provided for @poolWinner.
  ///
  /// In en, this message translates to:
  /// **'Player {number} wins!'**
  String poolWinner(int number);

  /// No description provided for @poolOpenTable.
  ///
  /// In en, this message translates to:
  /// **'Open table'**
  String get poolOpenTable;

  /// No description provided for @poolRolling.
  ///
  /// In en, this message translates to:
  /// **'Balls in motion…'**
  String get poolRolling;

  /// No description provided for @poolBallInHand.
  ///
  /// In en, this message translates to:
  /// **'Touch a clear spot to place the cue ball'**
  String get poolBallInHand;

  /// No description provided for @poolNoContact.
  ///
  /// In en, this message translates to:
  /// **'Foul: no ball contacted'**
  String get poolNoContact;

  /// No description provided for @poolWrongBall.
  ///
  /// In en, this message translates to:
  /// **'Foul: wrong ball first'**
  String get poolWrongBall;

  /// No description provided for @poolNoRail.
  ///
  /// In en, this message translates to:
  /// **'Foul: no rail after contact'**
  String get poolNoRail;

  /// No description provided for @poolIllegalBreak.
  ///
  /// In en, this message translates to:
  /// **'Foul: insufficient break'**
  String get poolIllegalBreak;

  /// No description provided for @poolCallPocket.
  ///
  /// In en, this message translates to:
  /// **'Tap a pocket to call the 8, then aim'**
  String get poolCallPocket;

  /// No description provided for @poolBreakHint.
  ///
  /// In en, this message translates to:
  /// **'Aim at the rack. Pull the power bar down and release to break.'**
  String get poolBreakHint;

  /// No description provided for @poolAimHint.
  ///
  /// In en, this message translates to:
  /// **'Touch to aim · Pull power down and release to shoot'**
  String get poolAimHint;

  /// No description provided for @poolPullRelease.
  ///
  /// In en, this message translates to:
  /// **'Pull down for power, release to shoot'**
  String get poolPullRelease;

  /// No description provided for @poolFineAim.
  ///
  /// In en, this message translates to:
  /// **'Fine aim'**
  String get poolFineAim;

  /// No description provided for @poolSpin.
  ///
  /// In en, this message translates to:
  /// **'Cue spin'**
  String get poolSpin;

  /// No description provided for @poolCenterSpin.
  ///
  /// In en, this message translates to:
  /// **'Centre'**
  String get poolCenterSpin;

  /// No description provided for @poolMute.
  ///
  /// In en, this message translates to:
  /// **'Mute sounds'**
  String get poolMute;

  /// No description provided for @poolUnmute.
  ///
  /// In en, this message translates to:
  /// **'Enable sounds'**
  String get poolUnmute;

  /// No description provided for @poolHowTo.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get poolHowTo;

  /// No description provided for @poolBackToGame.
  ///
  /// In en, this message translates to:
  /// **'Back to game'**
  String get poolBackToGame;

  /// No description provided for @poolModeHelp.
  ///
  /// In en, this message translates to:
  /// **'Start a fresh rack? Play against a friend on this phone, or practise alone.'**
  String get poolModeHelp;

  /// No description provided for @poolRulesHelp.
  ///
  /// In en, this message translates to:
  /// **'Touch the table to aim. Use fine aim for small adjustments. Pull the left power bar down and release to shoot. On the spin ball, top means follow, bottom means draw, and the sides add side spin.\n\nTwo-player casual rules: the table stays open after the break. The first legal coloured pot assigns solids or stripes. Keep your turn when you legally pot your group. A scratch, wrong first contact, or no rail after contact gives the other player ball in hand. A break needs a pot or four object balls to rails.\n\nClear your group before attempting the 8. Tap its intended pocket before shooting. Pocketing the 8 early, in another pocket, or with a foul loses. An 8 on the break is re-spotted. Only the 8 requires a called pocket in this casual mode.\n\nPractice: pocket all coloured balls before the 8. No turns or groups.'**
  String get poolRulesHelp;

  /// No description provided for @poolDoublesRulesHelp.
  ///
  /// In en, this message translates to:
  /// **'Four players form two teams: slots 1 and 3 versus slots 2 and 4. Teammates share solids or stripes and alternate shots whenever their team keeps the turn. A miss or foul passes the turn to the other team.\n\nThe table stays open after the break. The first legal coloured pot assigns each team\'s group. A scratch, wrong first contact, or no rail after contact gives the other team ball in hand. Clear your team\'s group before the 8 and tap its intended pocket before shooting. Pocketing the 8 early, in another pocket, or with a foul loses for the team.\n\nTouch the table to aim, then pull the power bar down and release to shoot. Use fine aim and cue spin for more control.'**
  String get poolDoublesRulesHelp;

  /// No description provided for @favoriteRooms.
  ///
  /// In en, this message translates to:
  /// **'Favourite rooms'**
  String get favoriteRooms;

  /// No description provided for @saveRoom.
  ///
  /// In en, this message translates to:
  /// **'Save room'**
  String get saveRoom;

  /// No description provided for @unsaveRoom.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get unsaveRoom;

  /// No description provided for @noFavoriteRooms.
  ///
  /// In en, this message translates to:
  /// **'Save rooms with the star to find them here.'**
  String get noFavoriteRooms;

  /// No description provided for @friendsOnline.
  ///
  /// In en, this message translates to:
  /// **'Friends online'**
  String get friendsOnline;

  /// No description provided for @friendOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get friendOnline;

  /// No description provided for @friendOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get friendOffline;

  /// No description provided for @joinFriend.
  ///
  /// In en, this message translates to:
  /// **'Join friend'**
  String get joinFriend;

  /// No description provided for @poolPractice.
  ///
  /// In en, this message translates to:
  /// **'8-ball · Practice'**
  String get poolPractice;

  /// No description provided for @poolInstructions.
  ///
  /// In en, this message translates to:
  /// **'Touch the table to aim, set the power, then shoot. Pocket all coloured balls before the 8. After a scratch, touch a clear spot to place the cue ball.'**
  String get poolInstructions;

  /// No description provided for @poolPower.
  ///
  /// In en, this message translates to:
  /// **'Shot power'**
  String get poolPower;

  /// No description provided for @poolShoot.
  ///
  /// In en, this message translates to:
  /// **'Shoot'**
  String get poolShoot;

  /// No description provided for @poolReset.
  ///
  /// In en, this message translates to:
  /// **'New rack'**
  String get poolReset;

  /// No description provided for @poolWon.
  ///
  /// In en, this message translates to:
  /// **'Table cleared!'**
  String get poolWon;

  /// No description provided for @poolLost.
  ///
  /// In en, this message translates to:
  /// **'8-ball pocketed too early. Try a new rack.'**
  String get poolLost;

  /// No description provided for @poolScratch.
  ///
  /// In en, this message translates to:
  /// **'Scratch — touch the table to place the cue ball.'**
  String get poolScratch;

  /// This language's own name, shown in the language picker. Never translate this into another language — it must always read in its own script.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navRooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get navRooms;

  /// No description provided for @navMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @rankingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rankings'**
  String get rankingsTitle;

  /// No description provided for @rankingsWeekly.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get rankingsWeekly;

  /// No description provided for @rankingsAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get rankingsAllTime;

  /// No description provided for @rankingsTopSenders.
  ///
  /// In en, this message translates to:
  /// **'Top senders'**
  String get rankingsTopSenders;

  /// No description provided for @rankingsTopReceivers.
  ///
  /// In en, this message translates to:
  /// **'Top receivers'**
  String get rankingsTopReceivers;

  /// No description provided for @rankingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gifts have been sent yet'**
  String get rankingsEmpty;

  /// No description provided for @rankingsGold.
  ///
  /// In en, this message translates to:
  /// **'{amount} Gold'**
  String rankingsGold(int amount);

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get notificationsEmpty;

  /// No description provided for @notificationsSomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get notificationsSomeone;

  /// No description provided for @notificationNewFollower.
  ///
  /// In en, this message translates to:
  /// **'{name} started following you'**
  String notificationNewFollower(String name);

  /// No description provided for @notificationFriendRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} sent you a friend request'**
  String notificationFriendRequest(String name);

  /// No description provided for @notificationFriendAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your friend request'**
  String notificationFriendAccepted(String name);

  /// No description provided for @notificationRoomInvitation.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to a room'**
  String notificationRoomInvitation(String name);

  /// No description provided for @notificationDirectMessage.
  ///
  /// In en, this message translates to:
  /// **'New message from {name}'**
  String notificationDirectMessage(String name);

  /// No description provided for @notificationRoomMention.
  ///
  /// In en, this message translates to:
  /// **'{name} mentioned you in {room}'**
  String notificationRoomMention(String name, String room);

  /// No description provided for @notificationRoomMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} wrote in your room {room}'**
  String notificationRoomMessage(String name, String room);

  /// No description provided for @notificationView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notificationView;

  /// No description provided for @categoryGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get categoryGames;

  /// No description provided for @categoryVoiceRooms.
  ///
  /// In en, this message translates to:
  /// **'Voice Rooms'**
  String get categoryVoiceRooms;

  /// No description provided for @categoryParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get categoryParty;

  /// No description provided for @categoryEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get categoryEvents;

  /// No description provided for @sectionPopularGames.
  ///
  /// In en, this message translates to:
  /// **'Popular Games'**
  String get sectionPopularGames;

  /// No description provided for @sectionRecommendedRooms.
  ///
  /// In en, this message translates to:
  /// **'Recommended Rooms'**
  String get sectionRecommendedRooms;

  /// No description provided for @homeRoomsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading rooms…'**
  String get homeRoomsLoading;

  /// No description provided for @homeRoomsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load rooms. Check your connection and try again.'**
  String get homeRoomsUnavailable;

  /// No description provided for @homeRoomsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get homeRoomsRetry;

  /// No description provided for @homeRoomsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No live rooms yet.'**
  String get homeRoomsEmpty;

  /// No description provided for @sectionQuickStart.
  ///
  /// In en, this message translates to:
  /// **'Quick Start'**
  String get sectionQuickStart;

  /// No description provided for @actionSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get actionSeeAll;

  /// No description provided for @actionMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get actionMore;

  /// No description provided for @actionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get actionSearch;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search people, names, rooms, or IDs'**
  String get searchHint;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search for a person by name or ID, or find a room by name or ID.'**
  String get searchPrompt;

  /// No description provided for @searchRoomHint.
  ///
  /// In en, this message translates to:
  /// **'Room name or 6-digit ID'**
  String get searchRoomHint;

  /// No description provided for @searchRoomPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search by room name or 6-digit ID, or choose a suggested room below.'**
  String get searchRoomPrompt;

  /// No description provided for @searchRoomSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggested rooms'**
  String get searchRoomSuggestions;

  /// No description provided for @searchRoomNoSuggestions.
  ///
  /// In en, this message translates to:
  /// **'No suggested rooms right now. Try a room name or its 6-digit ID.'**
  String get searchRoomNoSuggestions;

  /// No description provided for @searchRoomEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching rooms. Try another name or room ID.'**
  String get searchRoomEmpty;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @searchPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get searchPeople;

  /// No description provided for @searchRooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get searchRooms;

  /// No description provided for @searchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching people or rooms'**
  String get searchEmpty;

  /// No description provided for @searchUserId.
  ///
  /// In en, this message translates to:
  /// **'ID {id}'**
  String searchUserId(String id);

  /// No description provided for @searchRoomDetails.
  ///
  /// In en, this message translates to:
  /// **'Room {id} · {count} members'**
  String searchRoomDetails(String id, int count);

  /// No description provided for @actionPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get actionPlay;

  /// Under a game card. count arrives pre-formatted, e.g. '12.4K'.
  ///
  /// In en, this message translates to:
  /// **'{count} playing'**
  String playersPlaying(String count);

  /// No description provided for @bannerPlayGamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Play Games\nMake Friends'**
  String get bannerPlayGamesTitle;

  /// No description provided for @bannerPlayGamesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find a game. Join a room.\nPlay together.'**
  String get bannerPlayGamesSubtitle;

  /// No description provided for @bannerPlayGamesCta.
  ///
  /// In en, this message translates to:
  /// **'Start Now'**
  String get bannerPlayGamesCta;

  /// No description provided for @gameInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite to game'**
  String get gameInvite;

  /// No description provided for @gameInviteHint.
  ///
  /// In en, this message translates to:
  /// **'Invite friends or room members. They can join the lobby, or watch if the match has started.'**
  String get gameInviteHint;

  /// No description provided for @gameInviteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No friends or other room members to invite yet.'**
  String get gameInviteEmpty;

  /// No description provided for @gameInviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send this invitation. Please try again.'**
  String get gameInviteFailed;

  /// No description provided for @gameInvitation.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to a game'**
  String gameInvitation(String name);

  /// No description provided for @gameInvitationExpired.
  ///
  /// In en, this message translates to:
  /// **'This invitation has expired or the room is unavailable.'**
  String get gameInvitationExpired;

  /// No description provided for @gameRewardEarned.
  ///
  /// In en, this message translates to:
  /// **'+{gold} Gold earned'**
  String gameRewardEarned(int gold);

  /// No description provided for @gameRewardNotEligible.
  ///
  /// In en, this message translates to:
  /// **'No gold awarded: participation, duration or daily-limit requirements were not met.'**
  String get gameRewardNotEligible;

  /// No description provided for @gameRewardHistory.
  ///
  /// In en, this message translates to:
  /// **'Game completion reward'**
  String get gameRewardHistory;

  /// No description provided for @homeLinkError.
  ///
  /// In en, this message translates to:
  /// **'This link could not be opened.'**
  String get homeLinkError;

  /// No description provided for @homeOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Events & offers'**
  String get homeOffersTitle;

  /// No description provided for @homeOffersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active events or offers right now. Check back soon.'**
  String get homeOffersEmpty;

  /// No description provided for @homeOffersError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load offers. Please try again.'**
  String get homeOffersError;

  /// No description provided for @homeOpenOffer.
  ///
  /// In en, this message translates to:
  /// **'View offer'**
  String get homeOpenOffer;

  /// No description provided for @bannerTournamentTitle.
  ///
  /// In en, this message translates to:
  /// **'Party with\nfriends'**
  String get bannerTournamentTitle;

  /// No description provided for @bannerTournamentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Spy and Truth or Dare\nin your room.'**
  String get bannerTournamentSubtitle;

  /// No description provided for @bannerTournamentCta.
  ///
  /// In en, this message translates to:
  /// **'Party games'**
  String get bannerTournamentCta;

  /// No description provided for @bannerHostTitle.
  ///
  /// In en, this message translates to:
  /// **'Your room.\nYour people.'**
  String get bannerHostTitle;

  /// No description provided for @bannerHostSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open a voice room and grow\nyour audience.'**
  String get bannerHostSubtitle;

  /// No description provided for @bannerHostCta.
  ///
  /// In en, this message translates to:
  /// **'Create Room'**
  String get bannerHostCta;

  /// No description provided for @roomIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String roomIdLabel(String id);

  /// No description provided for @roomTagChatting.
  ///
  /// In en, this message translates to:
  /// **'Chatting'**
  String get roomTagChatting;

  /// No description provided for @roomFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get roomFollow;

  /// No description provided for @roomLike.
  ///
  /// In en, this message translates to:
  /// **'Like room'**
  String get roomLike;

  /// No description provided for @roomUnlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike room'**
  String get roomUnlike;

  /// No description provided for @roomMuteMember.
  ///
  /// In en, this message translates to:
  /// **'Mute microphone'**
  String get roomMuteMember;

  /// No description provided for @roomManageMembers.
  ///
  /// In en, this message translates to:
  /// **'Manage members'**
  String get roomManageMembers;

  /// No description provided for @roomMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get roomMembers;

  /// No description provided for @roomJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get roomJoined;

  /// No description provided for @roomKeepGroup.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get roomKeepGroup;

  /// No description provided for @roomKeepGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Keep this room open in a floating bubble.'**
  String get roomKeepGroupBody;

  /// No description provided for @roomReturnToRoom.
  ///
  /// In en, this message translates to:
  /// **'Return to {roomName}'**
  String roomReturnToRoom(String roomName);

  /// No description provided for @roomMusicTitle.
  ///
  /// In en, this message translates to:
  /// **'Room music'**
  String get roomMusicTitle;

  /// No description provided for @roomMusicShort.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get roomMusicShort;

  /// No description provided for @roomMusicLibrary.
  ///
  /// In en, this message translates to:
  /// **'Music library'**
  String get roomMusicLibrary;

  /// No description provided for @roomMusicYouTube.
  ///
  /// In en, this message translates to:
  /// **'YouTube link'**
  String get roomMusicYouTube;

  /// No description provided for @roomMusicLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a YouTube video link'**
  String get roomMusicLinkHint;

  /// No description provided for @roomMusicStart.
  ///
  /// In en, this message translates to:
  /// **'Play for room'**
  String get roomMusicStart;

  /// No description provided for @roomMusicOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'The room owner and moderators can choose and control music.'**
  String get roomMusicOwnerOnly;

  /// No description provided for @roomMusicNoTracks.
  ///
  /// In en, this message translates to:
  /// **'No approved tracks yet. Add them in the admin dashboard.'**
  String get roomMusicNoTracks;

  /// No description provided for @roomMusicTapPlay.
  ///
  /// In en, this message translates to:
  /// **'If playback is blocked, tap Play on the visible video.'**
  String get roomMusicTapPlay;

  /// No description provided for @roomMusicMovePlayer.
  ///
  /// In en, this message translates to:
  /// **'Drag video'**
  String get roomMusicMovePlayer;

  /// No description provided for @roomMusicClosePlayer.
  ///
  /// In en, this message translates to:
  /// **'Close video and pause audio here'**
  String get roomMusicClosePlayer;

  /// No description provided for @roomMusicReopenPlayer.
  ///
  /// In en, this message translates to:
  /// **'Show room video again'**
  String get roomMusicReopenPlayer;

  /// No description provided for @roomMusicPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get roomMusicPause;

  /// No description provided for @roomMusicPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous track'**
  String get roomMusicPrevious;

  /// No description provided for @roomMusicNext.
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get roomMusicNext;

  /// No description provided for @roomMusicResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get roomMusicResume;

  /// No description provided for @roomMusicStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get roomMusicStop;

  /// No description provided for @roomMusicNotPlaying.
  ///
  /// In en, this message translates to:
  /// **'No music playing'**
  String get roomMusicNotPlaying;

  /// No description provided for @roomMusicInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid YouTube video link.'**
  String get roomMusicInvalidLink;

  /// No description provided for @roomMusicUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not update room music. Try again.'**
  String get roomMusicUnavailable;

  /// No description provided for @roomMusicNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get roomMusicNowPlaying;

  /// No description provided for @roomMusicRightsNotice.
  ///
  /// In en, this message translates to:
  /// **'YouTube videos stay visible while playing. Approved library tracks can play as audio.'**
  String get roomMusicRightsNotice;

  /// No description provided for @roomLeaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get roomLeaveGroup;

  /// No description provided for @roomLeaveGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Remove your membership and leave this room. It will disappear from Mine.'**
  String get roomLeaveGroupBody;

  /// No description provided for @roomLeaveRoomKeepMembership.
  ///
  /// In en, this message translates to:
  /// **'Exit this room. Your group membership stays.'**
  String get roomLeaveRoomKeepMembership;

  /// No description provided for @roomMakeGroupMember.
  ///
  /// In en, this message translates to:
  /// **'Make group member'**
  String get roomMakeGroupMember;

  /// No description provided for @roomGroupMemberAdded.
  ///
  /// In en, this message translates to:
  /// **'Added as a group member'**
  String get roomGroupMemberAdded;

  /// No description provided for @profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile settings'**
  String get profileSettingsTitle;

  /// No description provided for @roomFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get roomFollowing;

  /// No description provided for @roomSeatOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get roomSeatOpen;

  /// No description provided for @roomSeatLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get roomSeatLocked;

  /// No description provided for @roomTakeSeat.
  ///
  /// In en, this message translates to:
  /// **'Take this seat'**
  String get roomTakeSeat;

  /// No description provided for @roomLeaveSeat.
  ///
  /// In en, this message translates to:
  /// **'Leave seat'**
  String get roomLeaveSeat;

  /// No description provided for @roomLockSeat.
  ///
  /// In en, this message translates to:
  /// **'Lock seat'**
  String get roomLockSeat;

  /// No description provided for @roomUnlockSeat.
  ///
  /// In en, this message translates to:
  /// **'Unlock seat'**
  String get roomUnlockSeat;

  /// No description provided for @roomViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get roomViewProfile;

  /// No description provided for @roomRemoveFromSeat.
  ///
  /// In en, this message translates to:
  /// **'Remove from seat'**
  String get roomRemoveFromSeat;

  /// No description provided for @roomCloseMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Close microphone'**
  String get roomCloseMicrophone;

  /// No description provided for @roomOpenMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Open microphone'**
  String get roomOpenMicrophone;

  /// No description provided for @roomRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove from room'**
  String get roomRemoveMember;

  /// No description provided for @roomBanMember.
  ///
  /// In en, this message translates to:
  /// **'Remove and ban'**
  String get roomBanMember;

  /// No description provided for @roomBannedUsers.
  ///
  /// In en, this message translates to:
  /// **'Banned users'**
  String get roomBannedUsers;

  /// No description provided for @roomNoBannedUsers.
  ///
  /// In en, this message translates to:
  /// **'No one is banned from this room.'**
  String get roomNoBannedUsers;

  /// No description provided for @roomRestrictedUsers.
  ///
  /// In en, this message translates to:
  /// **'Room blacklist'**
  String get roomRestrictedUsers;

  /// No description provided for @roomBanPermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent room ban'**
  String get roomBanPermanent;

  /// No description provided for @roomKickFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'Remove for 5 minutes'**
  String get roomKickFiveMinutes;

  /// No description provided for @roomKickFifteenMinutes.
  ///
  /// In en, this message translates to:
  /// **'Remove for 15 minutes'**
  String get roomKickFifteenMinutes;

  /// No description provided for @roomInviteToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Invite to speak'**
  String get roomInviteToSpeak;

  /// No description provided for @roomSpeakerInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitation to speak'**
  String get roomSpeakerInviteTitle;

  /// No description provided for @roomSpeakerInviteBody.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to take a seat. Your microphone will stay muted until you turn it on.'**
  String roomSpeakerInviteBody(String name);

  /// No description provided for @roomSpeakerIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get roomSpeakerIgnore;

  /// No description provided for @roomSpeakerAccept.
  ///
  /// In en, this message translates to:
  /// **'Take a seat'**
  String get roomSpeakerAccept;

  /// No description provided for @roomSpeakerInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation to speak sent'**
  String get roomSpeakerInviteSent;

  /// No description provided for @roomSpeakerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The invitation or microphone seat is no longer available.'**
  String get roomSpeakerUnavailable;

  /// No description provided for @roomFavoriteUsers.
  ///
  /// In en, this message translates to:
  /// **'People who liked this room'**
  String get roomFavoriteUsers;

  /// No description provided for @roomNoFavoriteUsers.
  ///
  /// In en, this message translates to:
  /// **'No one has liked this room yet.'**
  String get roomNoFavoriteUsers;

  /// No description provided for @notificationRoomFavorited.
  ///
  /// In en, this message translates to:
  /// **'{name} liked your room'**
  String notificationRoomFavorited(String name);

  /// No description provided for @roomRemovedUntil.
  ///
  /// In en, this message translates to:
  /// **'Removed until {date}'**
  String roomRemovedUntil(String date);

  /// No description provided for @roomUnban.
  ///
  /// In en, this message translates to:
  /// **'Unban'**
  String get roomUnban;

  /// No description provided for @roomSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Room settings'**
  String get roomSettingsTitle;

  /// No description provided for @roomSettingsDetails.
  ///
  /// In en, this message translates to:
  /// **'Room details'**
  String get roomSettingsDetails;

  /// No description provided for @roomSettingsAccess.
  ///
  /// In en, this message translates to:
  /// **'Discovery & access'**
  String get roomSettingsAccess;

  /// No description provided for @roomSettingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get roomSettingsAppearance;

  /// No description provided for @roomSettingsManagement.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get roomSettingsManagement;

  /// No description provided for @roomLockEntry.
  ///
  /// In en, this message translates to:
  /// **'Lock room entry'**
  String get roomLockEntry;

  /// No description provided for @roomPinSettings.
  ///
  /// In en, this message translates to:
  /// **'Room PIN'**
  String get roomPinSettings;

  /// No description provided for @roomPinProtected.
  ///
  /// In en, this message translates to:
  /// **'PIN required'**
  String get roomPinProtected;

  /// No description provided for @roomPinEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter room PIN'**
  String get roomPinEntryTitle;

  /// No description provided for @roomPinEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter room'**
  String get roomPinEnter;

  /// No description provided for @roomPinEntryBody.
  ///
  /// In en, this message translates to:
  /// **'Ask the room owner or a moderator for the six-digit PIN.'**
  String get roomPinEntryBody;

  /// No description provided for @roomPinHint.
  ///
  /// In en, this message translates to:
  /// **'Six-digit PIN'**
  String get roomPinHint;

  /// No description provided for @roomPinShow.
  ///
  /// In en, this message translates to:
  /// **'Show PIN'**
  String get roomPinShow;

  /// No description provided for @roomPinHide.
  ///
  /// In en, this message translates to:
  /// **'Hide PIN'**
  String get roomPinHide;

  /// No description provided for @roomPinInvalid.
  ///
  /// In en, this message translates to:
  /// **'Incorrect room PIN. Try again.'**
  String get roomPinInvalid;

  /// No description provided for @roomPinTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get roomPinTooMany;

  /// No description provided for @roomPinManageBody.
  ///
  /// In en, this message translates to:
  /// **'Only the room owner and moderators can view the current PIN.'**
  String get roomPinManageBody;

  /// No description provided for @roomPinCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get roomPinCurrent;

  /// No description provided for @roomPinNeedsReset.
  ///
  /// In en, this message translates to:
  /// **'Set the PIN again once to make it visible here.'**
  String get roomPinNeedsReset;

  /// No description provided for @roomPinLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the current PIN.'**
  String get roomPinLoadFailed;

  /// No description provided for @roomPinRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get roomPinRetry;

  /// No description provided for @roomPinSet.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get roomPinSet;

  /// No description provided for @roomPinRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get roomPinRemove;

  /// No description provided for @roomPinSaved.
  ///
  /// In en, this message translates to:
  /// **'Room PIN updated'**
  String get roomPinSaved;

  /// No description provided for @roomPinRemoved.
  ///
  /// In en, this message translates to:
  /// **'Room PIN removed'**
  String get roomPinRemoved;

  /// No description provided for @roomCloseRoom.
  ///
  /// In en, this message translates to:
  /// **'Close room'**
  String get roomCloseRoom;

  /// No description provided for @roomCloseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this room?'**
  String get roomCloseConfirmTitle;

  /// No description provided for @roomCloseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone will be disconnected and the room will no longer appear in discovery.'**
  String get roomCloseConfirmBody;

  /// No description provided for @roomLeaveRoom.
  ///
  /// In en, this message translates to:
  /// **'Leave room'**
  String get roomLeaveRoom;

  /// No description provided for @roomDropToLeave.
  ///
  /// In en, this message translates to:
  /// **'Drop to leave'**
  String get roomDropToLeave;

  /// No description provided for @roomLeaveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this room?'**
  String get roomLeaveConfirmTitle;

  /// No description provided for @roomLeaveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your seat will be released. You can join the room again later.'**
  String get roomLeaveConfirmBody;

  /// No description provided for @roomLeaveAudienceConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You can join the room again later.'**
  String get roomLeaveAudienceConfirmBody;

  /// No description provided for @gameRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Game request'**
  String get gameRequestTitle;

  /// No description provided for @gameRequestBody.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to play {game}.'**
  String gameRequestBody(String name, String game);

  /// No description provided for @gameRequestAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get gameRequestAccept;

  /// No description provided for @gameRequestDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get gameRequestDecline;

  /// No description provided for @roomChatHint.
  ///
  /// In en, this message translates to:
  /// **'Say something...'**
  String get roomChatHint;

  /// No description provided for @giftSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a gift'**
  String get giftSendTitle;

  /// No description provided for @giftRecipient.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get giftRecipient;

  /// No description provided for @giftNoRecipients.
  ///
  /// In en, this message translates to:
  /// **'There is nobody else in the room yet.'**
  String get giftNoRecipients;

  /// No description provided for @giftPrice.
  ///
  /// In en, this message translates to:
  /// **'{amount} Gold'**
  String giftPrice(int amount);

  /// No description provided for @giftSent.
  ///
  /// In en, this message translates to:
  /// **'Gift sent to {name}'**
  String giftSent(String name);

  /// No description provided for @giftFailed.
  ///
  /// In en, this message translates to:
  /// **'The gift could not be sent. Check your Gold balance and try again.'**
  String get giftFailed;

  /// No description provided for @giftLive.
  ///
  /// In en, this message translates to:
  /// **'{sender} sent {gift} to {recipient}'**
  String giftLive(String sender, String gift, String recipient);

  /// No description provided for @notificationGiftReceived.
  ///
  /// In en, this message translates to:
  /// **'{name} sent you a gift'**
  String notificationGiftReceived(String name);

  /// No description provided for @roomSystemSender.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get roomSystemSender;

  /// No description provided for @roomDescription.
  ///
  /// In en, this message translates to:
  /// **'Room introduction'**
  String get roomDescription;

  /// No description provided for @roomChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Room image'**
  String get roomChooseImage;

  /// No description provided for @roomChooseBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get roomChooseBackground;

  /// No description provided for @roomBackgroundPresets.
  ///
  /// In en, this message translates to:
  /// **'Choose a room background'**
  String get roomBackgroundPresets;

  /// No description provided for @roomBackgroundMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight lounge'**
  String get roomBackgroundMidnight;

  /// No description provided for @roomBackgroundCelestial.
  ///
  /// In en, this message translates to:
  /// **'Celestial sky'**
  String get roomBackgroundCelestial;

  /// No description provided for @roomBackgroundGarden.
  ///
  /// In en, this message translates to:
  /// **'Neon garden'**
  String get roomBackgroundGarden;

  /// No description provided for @roomBackgroundUploadOwn.
  ///
  /// In en, this message translates to:
  /// **'Upload my own image'**
  String get roomBackgroundUploadOwn;

  /// No description provided for @roomImageSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get roomImageSelected;

  /// No description provided for @roomMakeModerator.
  ///
  /// In en, this message translates to:
  /// **'Make moderator'**
  String get roomMakeModerator;

  /// No description provided for @roomRemoveModerator.
  ///
  /// In en, this message translates to:
  /// **'Remove moderator'**
  String get roomRemoveModerator;

  /// No description provided for @roomInvitationPopupTitle.
  ///
  /// In en, this message translates to:
  /// **'Room invitation'**
  String get roomInvitationPopupTitle;

  /// No description provided for @roomInvitationPopupBody.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to join {room}'**
  String roomInvitationPopupBody(String name, String room);

  /// No description provided for @roomInvitationDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get roomInvitationDecline;

  /// No description provided for @roomInvitationJoin.
  ///
  /// In en, this message translates to:
  /// **'Join room'**
  String get roomInvitationJoin;

  /// No description provided for @walletGiftSent.
  ///
  /// In en, this message translates to:
  /// **'Sent {emoji} {gift} to {name}'**
  String walletGiftSent(String emoji, String gift, String name);

  /// No description provided for @walletGiftReceived.
  ///
  /// In en, this message translates to:
  /// **'Received {emoji} {gift} from {name}'**
  String walletGiftReceived(String emoji, String gift, String name);

  /// No description provided for @roomGiftAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'{sender} sent {emoji} {gift} to {recipient}'**
  String roomGiftAnnouncement(
    String sender,
    String emoji,
    String gift,
    String recipient,
  );

  /// No description provided for @roomControlMic.
  ///
  /// In en, this message translates to:
  /// **'Mic'**
  String get roomControlMic;

  /// No description provided for @roomControlSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get roomControlSound;

  /// No description provided for @roomControlEffects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get roomControlEffects;

  /// No description provided for @roomEffectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a room effect'**
  String get roomEffectsTitle;

  /// No description provided for @roomEffectConfetti.
  ///
  /// In en, this message translates to:
  /// **'Confetti'**
  String get roomEffectConfetti;

  /// No description provided for @roomEffectHearts.
  ///
  /// In en, this message translates to:
  /// **'Hearts'**
  String get roomEffectHearts;

  /// No description provided for @roomEffectStars.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get roomEffectStars;

  /// No description provided for @roomEffectFireworks.
  ///
  /// In en, this message translates to:
  /// **'Fireworks'**
  String get roomEffectFireworks;

  /// No description provided for @roomEffectAurora.
  ///
  /// In en, this message translates to:
  /// **'Aurora ribbons'**
  String get roomEffectAurora;

  /// No description provided for @roomEffectBubbles.
  ///
  /// In en, this message translates to:
  /// **'Bubbles'**
  String get roomEffectBubbles;

  /// No description provided for @roomEffectComets.
  ///
  /// In en, this message translates to:
  /// **'Comets'**
  String get roomEffectComets;

  /// No description provided for @roomEffectSpotlight.
  ///
  /// In en, this message translates to:
  /// **'Spotlights'**
  String get roomEffectSpotlight;

  /// No description provided for @roomEffectPetals.
  ///
  /// In en, this message translates to:
  /// **'Petals'**
  String get roomEffectPetals;

  /// No description provided for @roomEffectAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'{sender} sent a room effect {emoji}'**
  String roomEffectAnnouncement(String sender, String emoji);

  /// No description provided for @roomLevelTitle.
  ///
  /// In en, this message translates to:
  /// **'Room level {level}'**
  String roomLevelTitle(int level);

  /// No description provided for @roomLevelProgress.
  ///
  /// In en, this message translates to:
  /// **'{gold} more Gold to level {level}'**
  String roomLevelProgress(int gold, int level);

  /// No description provided for @roomLevelMax.
  ///
  /// In en, this message translates to:
  /// **'This room is at the highest level'**
  String get roomLevelMax;

  /// No description provided for @roomLevelHelp.
  ///
  /// In en, this message translates to:
  /// **'The room levels up when people send gifts to each other in it.'**
  String get roomLevelHelp;

  /// No description provided for @roomMention.
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get roomMention;

  /// No description provided for @roomCardGiftCount.
  ///
  /// In en, this message translates to:
  /// **'{count} gifts'**
  String roomCardGiftCount(int count);

  /// No description provided for @roomSeatReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get roomSeatReserved;

  /// No description provided for @roomSeatReservedFor.
  ///
  /// In en, this message translates to:
  /// **'Reserved for {name}'**
  String roomSeatReservedFor(String name);

  /// No description provided for @roomLeaveSeatKeepBody.
  ///
  /// In en, this message translates to:
  /// **'You can leave it open for anyone, or lock it so it stays reserved for you.'**
  String get roomLeaveSeatKeepBody;

  /// No description provided for @roomLeaveSeatOpen.
  ///
  /// In en, this message translates to:
  /// **'Leave it open'**
  String get roomLeaveSeatOpen;

  /// No description provided for @roomLeaveSeatReserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve for me'**
  String get roomLeaveSeatReserve;

  /// No description provided for @roomEffectSettings.
  ///
  /// In en, this message translates to:
  /// **'Effect settings'**
  String get roomEffectSettings;

  /// No description provided for @roomEffectGifts.
  ///
  /// In en, this message translates to:
  /// **'Gift effects'**
  String get roomEffectGifts;

  /// No description provided for @roomEffectSounds.
  ///
  /// In en, this message translates to:
  /// **'Gift sounds'**
  String get roomEffectSounds;

  /// No description provided for @roomEffectEntrances.
  ///
  /// In en, this message translates to:
  /// **'Entrance effects'**
  String get roomEffectEntrances;

  /// No description provided for @roomEffectBanners.
  ///
  /// In en, this message translates to:
  /// **'Gift banners'**
  String get roomEffectBanners;

  /// No description provided for @roomEffectMusic.
  ///
  /// In en, this message translates to:
  /// **'Room music sound'**
  String get roomEffectMusic;

  /// No description provided for @roomEffectSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'These only change what you see and hear.'**
  String get roomEffectSettingsHelp;

  /// No description provided for @roomToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Room tools'**
  String get roomToolsTitle;

  /// No description provided for @roomBannerGift.
  ///
  /// In en, this message translates to:
  /// **'sent {gift} to {recipient}'**
  String roomBannerGift(String gift, String recipient);

  /// No description provided for @roomBannerEffect.
  ///
  /// In en, this message translates to:
  /// **'lit up the room'**
  String get roomBannerEffect;

  /// No description provided for @roomControlGame.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get roomControlGame;

  /// No description provided for @roomControlMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get roomControlMore;

  /// No description provided for @roomRewardReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get roomRewardReady;

  /// No description provided for @roomRewardClaimed.
  ///
  /// In en, this message translates to:
  /// **'+{amount} Gold claimed'**
  String roomRewardClaimed(int amount);

  /// No description provided for @roomLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get roomLiveBadge;

  /// No description provided for @roomGamePlaying.
  ///
  /// In en, this message translates to:
  /// **'Live · {count} playing'**
  String roomGamePlaying(int count);

  /// No description provided for @roomActiveGamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Live games in this room'**
  String get roomActiveGamesTitle;

  /// No description provided for @roomGameLobby.
  ///
  /// In en, this message translates to:
  /// **'Lobby · {count}/{capacity} players'**
  String roomGameLobby(int count, int capacity);

  /// No description provided for @roomGameJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get roomGameJoin;

  /// No description provided for @roomGameWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get roomGameWatch;

  /// No description provided for @roomGameContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get roomGameContinue;

  /// No description provided for @roomGameSpectating.
  ///
  /// In en, this message translates to:
  /// **'Watching this game'**
  String get roomGameSpectating;

  /// No description provided for @roomGameJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join. The lobby may have filled or the game has started.'**
  String get roomGameJoinFailed;

  /// No description provided for @gamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get gamesTitle;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get filterPopular;

  /// No description provided for @filterNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get filterNew;

  /// No description provided for @filterBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get filterBoard;

  /// No description provided for @filterParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get filterParty;

  /// No description provided for @filterAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get filterAction;

  /// No description provided for @gameCategoryBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get gameCategoryBoard;

  /// No description provided for @gameCategoryCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get gameCategoryCard;

  /// No description provided for @gameCategoryParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get gameCategoryParty;

  /// No description provided for @gameCategoryPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Puzzle'**
  String get gameCategoryPuzzle;

  /// No description provided for @gameCategoryAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get gameCategoryAction;

  /// No description provided for @gamesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get gamesEmptyTitle;

  /// No description provided for @gamesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No games match this filter.'**
  String get gamesEmptyBody;

  /// No description provided for @gameNotBuiltTitle.
  ///
  /// In en, this message translates to:
  /// **'Not built yet'**
  String get gameNotBuiltTitle;

  /// No description provided for @gameNotBuiltBody.
  ///
  /// In en, this message translates to:
  /// **'This is the UI shell. The game itself needs a rules engine and a server that owns the match state.'**
  String get gameNotBuiltBody;

  /// No description provided for @gameSyncTurnBased.
  ///
  /// In en, this message translates to:
  /// **'Planned: turn-based sync'**
  String get gameSyncTurnBased;

  /// No description provided for @gameSyncRealtime.
  ///
  /// In en, this message translates to:
  /// **'Planned: realtime sync'**
  String get gameSyncRealtime;

  /// No description provided for @gameChooseRoom.
  ///
  /// In en, this message translates to:
  /// **'Choose a room to play in'**
  String get gameChooseRoom;

  /// No description provided for @gameNoRooms.
  ///
  /// In en, this message translates to:
  /// **'No live rooms are available. Create a room first.'**
  String get gameNoRooms;

  /// No description provided for @gameJoiningRoom.
  ///
  /// In en, this message translates to:
  /// **'Joining room…'**
  String get gameJoiningRoom;

  /// No description provided for @truthDareTitle.
  ///
  /// In en, this message translates to:
  /// **'Truth or Dare'**
  String get truthDareTitle;

  /// No description provided for @truthDareNoGame.
  ///
  /// In en, this message translates to:
  /// **'No Truth or Dare game is running in this room.'**
  String get truthDareNoGame;

  /// No description provided for @truthDareCreate.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get truthDareCreate;

  /// No description provided for @truthDareLobbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Game lobby'**
  String get truthDareLobbyTitle;

  /// No description provided for @truthDareLobbyBody.
  ///
  /// In en, this message translates to:
  /// **'At least two people must be seated before the host starts.'**
  String get truthDareLobbyBody;

  /// No description provided for @truthDareStart.
  ///
  /// In en, this message translates to:
  /// **'Start game'**
  String get truthDareStart;

  /// No description provided for @truthDareWaitHost.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the room host…'**
  String get truthDareWaitHost;

  /// No description provided for @truthDareYourChoice.
  ///
  /// In en, this message translates to:
  /// **'It’s your turn. Choose Truth or Dare.'**
  String get truthDareYourChoice;

  /// No description provided for @truthDareWaitingChoice.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the current player to choose…'**
  String get truthDareWaitingChoice;

  /// No description provided for @truthDareTruth.
  ///
  /// In en, this message translates to:
  /// **'Truth'**
  String get truthDareTruth;

  /// No description provided for @truthDareDare.
  ///
  /// In en, this message translates to:
  /// **'Dare'**
  String get truthDareDare;

  /// No description provided for @truthDareNext.
  ///
  /// In en, this message translates to:
  /// **'Next turn'**
  String get truthDareNext;

  /// No description provided for @spyTitle.
  ///
  /// In en, this message translates to:
  /// **'Who’s the Spy?'**
  String get spyTitle;

  /// No description provided for @spyNoGame.
  ///
  /// In en, this message translates to:
  /// **'No spy round is running yet.'**
  String get spyNoGame;

  /// No description provided for @spyCreate.
  ///
  /// In en, this message translates to:
  /// **'Create round'**
  String get spyCreate;

  /// No description provided for @spyWaitHost.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the room host…'**
  String get spyWaitHost;

  /// No description provided for @spyLobbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to investigate?'**
  String get spyLobbyTitle;

  /// No description provided for @spyLobbyBody.
  ///
  /// In en, this message translates to:
  /// **'Seat at least three players. Everyone gets the same word except the spy.'**
  String get spyLobbyBody;

  /// No description provided for @spyStart.
  ///
  /// In en, this message translates to:
  /// **'Assign roles'**
  String get spyStart;

  /// No description provided for @spyYouAreSpy.
  ///
  /// In en, this message translates to:
  /// **'You are the spy'**
  String get spyYouAreSpy;

  /// No description provided for @spyYourWord.
  ///
  /// In en, this message translates to:
  /// **'Your secret word'**
  String get spyYourWord;

  /// No description provided for @spyBlendIn.
  ///
  /// In en, this message translates to:
  /// **'Listen carefully, blend in, and avoid being discovered.'**
  String get spyBlendIn;

  /// No description provided for @spyGiveClues.
  ///
  /// In en, this message translates to:
  /// **'Give clues without saying the word. Find the spy together.'**
  String get spyGiveClues;

  /// No description provided for @spyReveal.
  ///
  /// In en, this message translates to:
  /// **'Reveal the spy'**
  String get spyReveal;

  /// No description provided for @spyRevealed.
  ///
  /// In en, this message translates to:
  /// **'The spy was {name}'**
  String spyRevealed(String name);

  /// No description provided for @spyRoundFinished.
  ///
  /// In en, this message translates to:
  /// **'Round finished. The host can return and create another round.'**
  String get spyRoundFinished;

  /// No description provided for @truthDareEnd.
  ///
  /// In en, this message translates to:
  /// **'End game'**
  String get truthDareEnd;

  /// No description provided for @truthDareOpen.
  ///
  /// In en, this message translates to:
  /// **'Open game'**
  String get truthDareOpen;

  /// No description provided for @truthDareRoomOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Play inside a room'**
  String get truthDareRoomOnlyTitle;

  /// No description provided for @truthDareRoomOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Join a room, take a seat, then tap the game button in the room header.'**
  String get truthDareRoomOnlyBody;

  /// No description provided for @truthDareTurn.
  ///
  /// In en, this message translates to:
  /// **'Turn {number}'**
  String truthDareTurn(int number);

  /// No description provided for @createTitle.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createTitle;

  /// No description provided for @createRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a Room'**
  String get createRoomTitle;

  /// No description provided for @createRoomSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start a voice room and\ninvite your friends'**
  String get createRoomSubtitle;

  /// No description provided for @createRoomCta.
  ///
  /// In en, this message translates to:
  /// **'Create Room'**
  String get createRoomCta;

  /// No description provided for @createRoomName.
  ///
  /// In en, this message translates to:
  /// **'Room name'**
  String get createRoomName;

  /// No description provided for @createRoomNameHint.
  ///
  /// In en, this message translates to:
  /// **'Give your room a name'**
  String get createRoomNameHint;

  /// No description provided for @createRoomLanguage.
  ///
  /// In en, this message translates to:
  /// **'Room language'**
  String get createRoomLanguage;

  /// No description provided for @createRoomTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get createRoomTopic;

  /// No description provided for @createRoomTopicChatting.
  ///
  /// In en, this message translates to:
  /// **'Chatting'**
  String get createRoomTopicChatting;

  /// No description provided for @createRoomTopicGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get createRoomTopicGaming;

  /// No description provided for @createRoomTopicMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get createRoomTopicMusic;

  /// No description provided for @createRoomTopicParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get createRoomTopicParty;

  /// No description provided for @createRoomSubmit.
  ///
  /// In en, this message translates to:
  /// **'Open Room'**
  String get createRoomSubmit;

  /// No description provided for @createRoomNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a room name'**
  String get createRoomNameRequired;

  /// No description provided for @createRoomNameShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 2 characters'**
  String get createRoomNameShort;

  /// No description provided for @goLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Go Live'**
  String get goLiveTitle;

  /// No description provided for @goLiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share your moments\nwith everyone'**
  String get goLiveSubtitle;

  /// No description provided for @goLiveCta.
  ///
  /// In en, this message translates to:
  /// **'Go Live'**
  String get goLiveCta;

  /// No description provided for @messagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagesTitle;

  /// No description provided for @messagesNewChat.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get messagesNewChat;

  /// No description provided for @messagesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search conversations'**
  String get messagesSearchHint;

  /// No description provided for @messagesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Start a new conversation.'**
  String get messagesEmpty;

  /// No description provided for @messagesDiscoverEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet. Meet someone new below.'**
  String get messagesDiscoverEmpty;

  /// No description provided for @messagesSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching conversations.'**
  String get messagesSearchEmpty;

  /// No description provided for @messagesVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get messagesVoiceNote;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profilePersonalTitle.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get profilePersonalTitle;

  /// No description provided for @profileOpenDetails.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get profileOpenDetails;

  /// No description provided for @profileMyMoments.
  ///
  /// In en, this message translates to:
  /// **'My Moments'**
  String get profileMyMoments;

  /// No description provided for @profileNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters.'**
  String get profileNameTooShort;

  /// No description provided for @profileFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profileFollowing;

  /// No description provided for @profileVisitors.
  ///
  /// In en, this message translates to:
  /// **'Profile visitors'**
  String get profileVisitors;

  /// No description provided for @profileNoVisitors.
  ///
  /// In en, this message translates to:
  /// **'No one has viewed your profile yet.'**
  String get profileNoVisitors;

  /// No description provided for @profileWatchGame.
  ///
  /// In en, this message translates to:
  /// **'Watch game'**
  String get profileWatchGame;

  /// No description provided for @profileWatchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This game is unavailable to watch right now.'**
  String get profileWatchUnavailable;

  /// No description provided for @profileFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get profileFollowers;

  /// No description provided for @profileFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get profileFriends;

  /// No description provided for @profileCoinBalance.
  ///
  /// In en, this message translates to:
  /// **'Gold balance'**
  String get profileCoinBalance;

  /// No description provided for @profileTopUp.
  ///
  /// In en, this message translates to:
  /// **'Top Up'**
  String get profileTopUp;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold wallet'**
  String get walletTitle;

  /// No description provided for @walletHistory.
  ///
  /// In en, this message translates to:
  /// **'Transaction history'**
  String get walletHistory;

  /// No description provided for @walletEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Gold transactions yet.'**
  String get walletEmpty;

  /// No description provided for @walletPurchasesLater.
  ///
  /// In en, this message translates to:
  /// **'Gold purchases will be enabled after secure Apple and Google receipt verification is connected.'**
  String get walletPurchasesLater;

  /// No description provided for @profileWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get profileWallet;

  /// No description provided for @profileBackpack.
  ///
  /// In en, this message translates to:
  /// **'Backpack'**
  String get profileBackpack;

  /// No description provided for @profileAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get profileAchievements;

  /// No description provided for @profileHelp.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get profileHelp;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileNotDesignedNote.
  ///
  /// In en, this message translates to:
  /// **'This screen was not in the mockup — layout is a proposal.'**
  String get profileNotDesignedNote;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEdit;

  /// No description provided for @profileChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get profileChangePhoto;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated.'**
  String get profilePhotoUpdated;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload that photo. Choose a JPG or PNG up to 24 MB.'**
  String get profilePhotoFailed;

  /// No description provided for @profileChangeBanner.
  ///
  /// In en, this message translates to:
  /// **'Change profile banner'**
  String get profileChangeBanner;

  /// No description provided for @profileBannerUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile banner updated.'**
  String get profileBannerUpdated;

  /// No description provided for @profileBannerFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload that banner. Choose a JPG or PNG up to 24 MB.'**
  String get profileBannerFailed;

  /// No description provided for @profileUsePhoto.
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get profileUsePhoto;

  /// No description provided for @profileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profileBio;

  /// No description provided for @profileBioHint.
  ///
  /// In en, this message translates to:
  /// **'Tell people a little about yourself'**
  String get profileBioHint;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get profileSave;

  /// No description provided for @profileMessagePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Who can message me'**
  String get profileMessagePrivacy;

  /// No description provided for @profilePrivacyEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get profilePrivacyEveryone;

  /// No description provided for @profilePrivacyFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get profilePrivacyFollowers;

  /// No description provided for @profilePrivacyNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get profilePrivacyNobody;

  /// No description provided for @profileFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get profileFollow;

  /// No description provided for @profileUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get profileUnfollow;

  /// No description provided for @profileMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get profileMessage;

  /// No description provided for @profileBlock.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get profileBlock;

  /// No description provided for @profileUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock user'**
  String get profileUnblock;

  /// No description provided for @privacySafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & safety'**
  String get privacySafetyTitle;

  /// No description provided for @privacyMessagesDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose who can start a direct conversation with you.'**
  String get privacyMessagesDescription;

  /// No description provided for @privacyBlockedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts'**
  String get privacyBlockedAccounts;

  /// No description provided for @privacyBlockedDescription.
  ///
  /// In en, this message translates to:
  /// **'Blocked people cannot view your profile, message you, follow you, or send invitations.'**
  String get privacyBlockedDescription;

  /// No description provided for @privacyNoBlockedAccounts.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone'**
  String get privacyNoBlockedAccounts;

  /// No description provided for @privacyUnblockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}?'**
  String privacyUnblockTitle(String name);

  /// No description provided for @privacyUnblockBody.
  ///
  /// In en, this message translates to:
  /// **'They will be able to find and contact you again based on your privacy settings.'**
  String get privacyUnblockBody;

  /// No description provided for @profileActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t do that. Please try again.'**
  String get profileActionFailed;

  /// No description provided for @profileMessagesClosed.
  ///
  /// In en, this message translates to:
  /// **'This user isn\'t accepting your messages.'**
  String get profileMessagesClosed;

  /// No description provided for @profileBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String profileBlockTitle(String name);

  /// No description provided for @profileBlockBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be removed from each other\'s friends, followers and connections, and they won\'t be able to contact you.'**
  String get profileBlockBody;

  /// No description provided for @profileShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get profileShowMore;

  /// No description provided for @socialRemoveFriendTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from friends?'**
  String socialRemoveFriendTitle(String name);

  /// No description provided for @socialRemoveFriendBody.
  ///
  /// In en, this message translates to:
  /// **'To be friends again, you\'ll need to send a new request.'**
  String get socialRemoveFriendBody;

  /// No description provided for @profileReport.
  ///
  /// In en, this message translates to:
  /// **'Report user'**
  String get profileReport;

  /// No description provided for @profileReportReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get profileReportReason;

  /// No description provided for @profileReportDetails.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get profileReportDetails;

  /// No description provided for @profileReportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent to the moderation team.'**
  String get profileReportSent;

  /// No description provided for @profileReportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get profileReportHarassment;

  /// No description provided for @profileReportSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get profileReportSpam;

  /// No description provided for @profileReportImpersonation.
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get profileReportImpersonation;

  /// No description provided for @profileReportInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get profileReportInappropriate;

  /// No description provided for @profileReportOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get profileReportOther;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @socialTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends & social'**
  String get socialTitle;

  /// No description provided for @socialFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get socialFriends;

  /// No description provided for @socialRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get socialRequests;

  /// No description provided for @socialInvitations.
  ///
  /// In en, this message translates to:
  /// **'Room invites'**
  String get socialInvitations;

  /// No description provided for @socialAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get socialAccept;

  /// No description provided for @socialDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get socialDecline;

  /// No description provided for @socialAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get socialAddFriend;

  /// No description provided for @socialFindPeopleHint.
  ///
  /// In en, this message translates to:
  /// **'Name or 6-digit user ID'**
  String get socialFindPeopleHint;

  /// No description provided for @socialFindPeopleHelp.
  ///
  /// In en, this message translates to:
  /// **'Search for someone by name or their 6-digit ID to send a friend request.'**
  String get socialFindPeopleHelp;

  /// No description provided for @socialNoPeople.
  ///
  /// In en, this message translates to:
  /// **'No people found. Try another name or ID.'**
  String get socialNoPeople;

  /// No description provided for @socialRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get socialRequested;

  /// No description provided for @socialRequestUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request. You may already be connected.'**
  String get socialRequestUnavailable;

  /// No description provided for @socialRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent.'**
  String get socialRequestSent;

  /// No description provided for @socialRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Request pending'**
  String get socialRequestPending;

  /// No description provided for @socialRequestReceived.
  ///
  /// In en, this message translates to:
  /// **'Request received'**
  String get socialRequestReceived;

  /// No description provided for @socialAlreadyFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get socialAlreadyFriends;

  /// No description provided for @socialRemoveFriend.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get socialRemoveFriend;

  /// No description provided for @socialRemoveFollower.
  ///
  /// In en, this message translates to:
  /// **'Remove follower'**
  String get socialRemoveFollower;

  /// No description provided for @socialUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get socialUnfollow;

  /// No description provided for @roomJoinRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Request pending'**
  String get roomJoinRequestPending;

  /// No description provided for @roomJoinRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to room admins'**
  String get roomJoinRequestSent;

  /// No description provided for @roomJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'Membership requests'**
  String get roomJoinRequests;

  /// No description provided for @roomNoJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests'**
  String get roomNoJoinRequests;

  /// No description provided for @photoCropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop photo'**
  String get photoCropTitle;

  /// No description provided for @photoCropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to position and pinch to zoom'**
  String get photoCropHint;

  /// No description provided for @photoCropZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get photoCropZoom;

  /// No description provided for @socialInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get socialInvite;

  /// No description provided for @roomInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite to room'**
  String get roomInviteTitle;

  /// No description provided for @roomInviteSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or ID'**
  String get roomInviteSearchHint;

  /// No description provided for @roomInviteSearchShort.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters to search.'**
  String get roomInviteSearchShort;

  /// No description provided for @roomInviteSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get roomInviteSearchResults;

  /// No description provided for @roomInviteNoFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends to invite here. Search for someone by name or ID.'**
  String get roomInviteNoFriends;

  /// No description provided for @roomInviteNoResults.
  ///
  /// In en, this message translates to:
  /// **'No people found.'**
  String get roomInviteNoResults;

  /// No description provided for @roomInviteLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load friends.'**
  String get roomInviteLoadError;

  /// No description provided for @roomInviteSearchError.
  ///
  /// In en, this message translates to:
  /// **'Could not search people. Try again.'**
  String get roomInviteSearchError;

  /// No description provided for @roomInviteAction.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get roomInviteAction;

  /// No description provided for @roomInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get roomInviteSent;

  /// No description provided for @roomInviteSendError.
  ///
  /// In en, this message translates to:
  /// **'Could not send the invitation. This person may be unavailable.'**
  String get roomInviteSendError;

  /// No description provided for @roomInviteLoadingFriends.
  ///
  /// In en, this message translates to:
  /// **'Loading friends…'**
  String get roomInviteLoadingFriends;

  /// No description provided for @roomInviteSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get roomInviteSearching;

  /// No description provided for @socialInvited.
  ///
  /// In en, this message translates to:
  /// **'Room invitation sent.'**
  String get socialInvited;

  /// No description provided for @socialEmptyFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends yet.'**
  String get socialEmptyFriends;

  /// No description provided for @socialEmptyRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending friend requests.'**
  String get socialEmptyRequests;

  /// No description provided for @friendRequestPopupTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend request'**
  String get friendRequestPopupTitle;

  /// No description provided for @friendRequestPopupBody.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to add you as a friend.'**
  String friendRequestPopupBody(String name);

  /// No description provided for @friendRequestPopupLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get friendRequestPopupLater;

  /// No description provided for @friendRequestPopupDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get friendRequestPopupDecline;

  /// No description provided for @friendRequestPopupAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get friendRequestPopupAccept;

  /// No description provided for @friendRequestPopupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not answer the friend request. Please try again.'**
  String get friendRequestPopupUnavailable;

  /// No description provided for @socialEmptyInvites.
  ///
  /// In en, this message translates to:
  /// **'No pending room invitations.'**
  String get socialEmptyInvites;

  /// No description provided for @socialJoinRoom.
  ///
  /// In en, this message translates to:
  /// **'Join room'**
  String get socialJoinRoom;

  /// No description provided for @roomsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get roomsTitle;

  /// No description provided for @roomsMine.
  ///
  /// In en, this message translates to:
  /// **'My Room'**
  String get roomsMine;

  /// No description provided for @roomsMemberships.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get roomsMemberships;

  /// No description provided for @roomsFollowing.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get roomsFollowing;

  /// No description provided for @roomsFollowingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Rooms appear here when your membership is approved.'**
  String get roomsFollowingEmpty;

  /// No description provided for @roomsRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get roomsRecent;

  /// No description provided for @roomsRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Rooms you enter will appear here.'**
  String get roomsRecentEmpty;

  /// No description provided for @roomsLiked.
  ///
  /// In en, this message translates to:
  /// **'Liked rooms'**
  String get roomsLiked;

  /// No description provided for @roomsLikedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap a room’s heart to find it here.'**
  String get roomsLikedEmpty;

  /// No description provided for @roomsLiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No live rooms right now.'**
  String get roomsLiveEmpty;

  /// No description provided for @roomsBrowseCountries.
  ///
  /// In en, this message translates to:
  /// **'Browse by country'**
  String get roomsBrowseCountries;

  /// No description provided for @roomsExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get roomsExplore;

  /// No description provided for @roomsCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get roomsCountry;

  /// No description provided for @roomsRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get roomsRecommended;

  /// No description provided for @roomsPk.
  ///
  /// In en, this message translates to:
  /// **'PK'**
  String get roomsPk;

  /// No description provided for @roomsGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get roomsGames;

  /// No description provided for @roomsLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get roomsLive;

  /// No description provided for @roomsMyGroups.
  ///
  /// In en, this message translates to:
  /// **'My rooms'**
  String get roomsMyGroups;

  /// No description provided for @roomsJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined rooms'**
  String get roomsJoined;

  /// No description provided for @roomsMineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rooms here yet. Explore rooms to join one.'**
  String get roomsMineEmpty;

  /// No description provided for @roomsExploreAction.
  ///
  /// In en, this message translates to:
  /// **'Explore rooms'**
  String get roomsExploreAction;

  /// No description provided for @roomsExploreEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rooms match this filter yet.'**
  String get roomsExploreEmpty;

  /// No description provided for @roomsChooseCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose a country'**
  String get roomsChooseCountry;

  /// No description provided for @roomsSearchCountries.
  ///
  /// In en, this message translates to:
  /// **'Search countries'**
  String get roomsSearchCountries;

  /// No description provided for @roomsNoCountries.
  ///
  /// In en, this message translates to:
  /// **'No countries found.'**
  String get roomsNoCountries;

  /// No description provided for @roomsCountryCount.
  ///
  /// In en, this message translates to:
  /// **'Rooms: {count}'**
  String roomsCountryCount(int count);

  /// No description provided for @roomsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get roomsCountLabel;

  /// No description provided for @roomsCountryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rooms in this country yet.'**
  String get roomsCountryEmpty;

  /// No description provided for @roomsCountrySelect.
  ///
  /// In en, this message translates to:
  /// **'Select a country to explore rooms'**
  String get roomsCountrySelect;

  /// No description provided for @roomsFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured rooms'**
  String get roomsFeatured;

  /// No description provided for @roomsBrowseFeatured.
  ///
  /// In en, this message translates to:
  /// **'Discover live rooms'**
  String get roomsBrowseFeatured;

  /// No description provided for @roomsCountryOptional.
  ///
  /// In en, this message translates to:
  /// **'Room country (optional)'**
  String get roomsCountryOptional;

  /// No description provided for @roomsClearCountry.
  ///
  /// In en, this message translates to:
  /// **'Clear country'**
  String get roomsClearCountry;

  /// No description provided for @authCountry.
  ///
  /// In en, this message translates to:
  /// **'Your country'**
  String get authCountry;

  /// No description provided for @authCountryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose your country to continue.'**
  String get authCountryRequired;

  /// No description provided for @languagePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languagePickerTitle;

  /// Follow the phone's own language setting instead of a fixed choice.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefault;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to get back to your rooms'**
  String get authWelcomeSubtitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get authSignUpTitle;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join the rooms, play the games'**
  String get authSignUpSubtitle;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authSignUp;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccount;

  /// No description provided for @authSignUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authSignUpLink;

  /// No description provided for @authSignInLink.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInLink;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get authSignOut;

  /// No description provided for @authTermsAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Service and Privacy Policy'**
  String get authTermsAgree;

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authResetTitle;

  /// No description provided for @authResetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the email you signed up with and we\'ll send you a link to set a new password.'**
  String get authResetBody;

  /// No description provided for @authResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get authResetSend;

  /// No description provided for @authResetSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get authResetSentTitle;

  /// No description provided for @authResetSentBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a reset link to {email}'**
  String authResetSentBody(String email);

  /// No description provided for @authResetBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authResetBackToSignIn;

  /// No description provided for @valUsernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a username'**
  String get valUsernameRequired;

  /// No description provided for @valUsernameShort.
  ///
  /// In en, this message translates to:
  /// **'At least 3 characters'**
  String get valUsernameShort;

  /// No description provided for @valEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get valEmailRequired;

  /// No description provided for @valEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like an email address'**
  String get valEmailInvalid;

  /// No description provided for @valPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get valPasswordRequired;

  /// No description provided for @valPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get valPasswordShort;

  /// No description provided for @valPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get valPasswordMismatch;

  /// No description provided for @valTermsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept the terms to continue'**
  String get valTermsRequired;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Try again.'**
  String get errorTimeout;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get errorTooManyRequests;

  /// Last-resort message when the failure has no useful detail. Never show a status code or a stack trace to a user.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnexpected;

  /// No description provided for @roomWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {name}'**
  String roomWelcomeTitle(String name);

  /// No description provided for @roomWelcomeContinue.
  ///
  /// In en, this message translates to:
  /// **'Enter room'**
  String get roomWelcomeContinue;

  /// No description provided for @roomInformation.
  ///
  /// In en, this message translates to:
  /// **'Room information'**
  String get roomInformation;

  /// No description provided for @roomInformationClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get roomInformationClose;

  /// No description provided for @roomNoDescription.
  ///
  /// In en, this message translates to:
  /// **'Welcome to the room.'**
  String get roomNoDescription;

  /// No description provided for @roomImageUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading room image…'**
  String get roomImageUploading;

  /// No description provided for @roomImageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Room image updated.'**
  String get roomImageUpdated;

  /// No description provided for @roomImageUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload that image. Choose a JPG or PNG up to 24 MB.'**
  String get roomImageUploadFailed;

  /// No description provided for @achievementsIntro.
  ///
  /// In en, this message translates to:
  /// **'Play, host, and connect to earn badges.'**
  String get achievementsIntro;

  /// No description provided for @achievementsEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get achievementsEarned;

  /// No description provided for @achievementsProgress.
  ///
  /// In en, this message translates to:
  /// **'{progress} of {target}'**
  String achievementsProgress(int progress, int target);

  /// No description provided for @achievementsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load achievements. Try again.'**
  String get achievementsLoadFailed;

  /// No description provided for @achievementFirstGame.
  ///
  /// In en, this message translates to:
  /// **'First game'**
  String get achievementFirstGame;

  /// No description provided for @achievementFirstGameHint.
  ///
  /// In en, this message translates to:
  /// **'Finish a game with friends.'**
  String get achievementFirstGameHint;

  /// No description provided for @achievementFiveGames.
  ///
  /// In en, this message translates to:
  /// **'Game regular'**
  String get achievementFiveGames;

  /// No description provided for @achievementFiveGamesHint.
  ///
  /// In en, this message translates to:
  /// **'Finish five games.'**
  String get achievementFiveGamesHint;

  /// No description provided for @achievementFirstRoom.
  ///
  /// In en, this message translates to:
  /// **'First host'**
  String get achievementFirstRoom;

  /// No description provided for @achievementFirstRoomHint.
  ///
  /// In en, this message translates to:
  /// **'Create your first room.'**
  String get achievementFirstRoomHint;

  /// No description provided for @achievementThreeRooms.
  ///
  /// In en, this message translates to:
  /// **'Room maker'**
  String get achievementThreeRooms;

  /// No description provided for @achievementThreeRoomsHint.
  ///
  /// In en, this message translates to:
  /// **'Create three rooms.'**
  String get achievementThreeRoomsHint;

  /// No description provided for @achievementFirstFriend.
  ///
  /// In en, this message translates to:
  /// **'First friend'**
  String get achievementFirstFriend;

  /// No description provided for @achievementFirstFriendHint.
  ///
  /// In en, this message translates to:
  /// **'Make a friend.'**
  String get achievementFirstFriendHint;

  /// No description provided for @achievementFiveFriends.
  ///
  /// In en, this message translates to:
  /// **'Circle of friends'**
  String get achievementFiveFriends;

  /// No description provided for @achievementFiveFriendsHint.
  ///
  /// In en, this message translates to:
  /// **'Make five friends.'**
  String get achievementFiveFriendsHint;

  /// No description provided for @roomShareLink.
  ///
  /// In en, this message translates to:
  /// **'Share room link'**
  String get roomShareLink;

  /// No description provided for @roomLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Room link copied. Send it to a friend!'**
  String get roomLinkCopied;

  /// No description provided for @roomLinkLoading.
  ///
  /// In en, this message translates to:
  /// **'Opening room…'**
  String get roomLinkLoading;

  /// No description provided for @roomLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This room is no longer available.'**
  String get roomLinkUnavailable;

  /// No description provided for @roomLinkRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get roomLinkRetry;

  /// No description provided for @homeFindFriends.
  ///
  /// In en, this message translates to:
  /// **'Find friends'**
  String get homeFindFriends;

  /// No description provided for @homeYourFriends.
  ///
  /// In en, this message translates to:
  /// **'Your friends'**
  String get homeYourFriends;

  /// No description provided for @homeOtherPeople.
  ///
  /// In en, this message translates to:
  /// **'Other people'**
  String get homeOtherPeople;

  /// No description provided for @homeOtherPeopleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No new people to suggest right now.'**
  String get homeOtherPeopleEmpty;

  /// No description provided for @homeFriendJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get homeFriendJoin;

  /// No description provided for @homeFriendLevel.
  ///
  /// In en, this message translates to:
  /// **'Lv. {level}'**
  String homeFriendLevel(int level);

  /// No description provided for @profileDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get profileDetails;

  /// No description provided for @profileIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String profileIdLabel(String id);

  /// No description provided for @profileIdCopied.
  ///
  /// In en, this message translates to:
  /// **'ID copied'**
  String get profileIdCopied;

  /// No description provided for @profileMemberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {year}'**
  String profileMemberSince(int year);

  /// No description provided for @profileAboutTab.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get profileAboutTab;

  /// No description provided for @profileMomentsTab.
  ///
  /// In en, this message translates to:
  /// **'Moments ({count})'**
  String profileMomentsTab(int count);

  /// No description provided for @profileChatRooms.
  ///
  /// In en, this message translates to:
  /// **'Chat rooms'**
  String get profileChatRooms;

  /// No description provided for @profileNoRooms.
  ///
  /// In en, this message translates to:
  /// **'No joined rooms yet.'**
  String get profileNoRooms;

  /// No description provided for @profileGameStats.
  ///
  /// In en, this message translates to:
  /// **'Game stats'**
  String get profileGameStats;

  /// No description provided for @profileNoGames.
  ///
  /// In en, this message translates to:
  /// **'No finished games yet.'**
  String get profileNoGames;

  /// No description provided for @profileMatches.
  ///
  /// In en, this message translates to:
  /// **'{count} matches'**
  String profileMatches(int count);

  /// No description provided for @profileGiftsReceived.
  ///
  /// In en, this message translates to:
  /// **'Gifts received'**
  String get profileGiftsReceived;

  /// No description provided for @profileNoGifts.
  ///
  /// In en, this message translates to:
  /// **'No gifts received yet.'**
  String get profileNoGifts;

  /// No description provided for @profileNoMoments.
  ///
  /// In en, this message translates to:
  /// **'No moments yet.'**
  String get profileNoMoments;

  /// No description provided for @profileRelationships.
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get profileRelationships;

  /// No description provided for @relationshipDating.
  ///
  /// In en, this message translates to:
  /// **'In a relationship'**
  String get relationshipDating;

  /// No description provided for @relationshipEngaged.
  ///
  /// In en, this message translates to:
  /// **'Engaged'**
  String get relationshipEngaged;

  /// No description provided for @relationshipMarried.
  ///
  /// In en, this message translates to:
  /// **'Married'**
  String get relationshipMarried;

  /// No description provided for @relationshipBrotherhood.
  ///
  /// In en, this message translates to:
  /// **'Brotherhood'**
  String get relationshipBrotherhood;

  /// No description provided for @relationshipRequest.
  ///
  /// In en, this message translates to:
  /// **'Request a connection'**
  String get relationshipRequest;

  /// No description provided for @relationshipRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a relationship'**
  String get relationshipRequestTitle;

  /// No description provided for @relationshipPendingOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Waiting for acceptance'**
  String get relationshipPendingOutgoing;

  /// No description provided for @relationshipPendingIncoming.
  ///
  /// In en, this message translates to:
  /// **'Needs your answer'**
  String get relationshipPendingIncoming;

  /// No description provided for @relationshipChangeOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Change request sent'**
  String get relationshipChangeOutgoing;

  /// No description provided for @relationshipChangeIncoming.
  ///
  /// In en, this message translates to:
  /// **'Change needs your answer'**
  String get relationshipChangeIncoming;

  /// No description provided for @relationshipAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get relationshipAccept;

  /// No description provided for @relationshipDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get relationshipDecline;

  /// No description provided for @relationshipCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get relationshipCancel;

  /// No description provided for @relationshipChange.
  ///
  /// In en, this message translates to:
  /// **'Change type'**
  String get relationshipChange;

  /// No description provided for @relationshipEnd.
  ///
  /// In en, this message translates to:
  /// **'End connection'**
  String get relationshipEnd;

  /// No description provided for @relationshipEndConfirm.
  ///
  /// In en, this message translates to:
  /// **'End this connection?'**
  String get relationshipEndConfirm;

  /// No description provided for @relationshipUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not update the relationship. Please try again.'**
  String get relationshipUnavailable;

  /// No description provided for @relationshipNoConnections.
  ///
  /// In en, this message translates to:
  /// **'No connections yet.'**
  String get relationshipNoConnections;

  /// No description provided for @relationshipPopupTitle.
  ///
  /// In en, this message translates to:
  /// **'Relationship request'**
  String get relationshipPopupTitle;

  /// No description provided for @relationshipPopupRequestBody.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to connect with you as {type}.'**
  String relationshipPopupRequestBody(String name, String type);

  /// No description provided for @relationshipPopupChangeBody.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to change your connection to {type}.'**
  String relationshipPopupChangeBody(String name, String type);

  /// No description provided for @relationshipPopupLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get relationshipPopupLater;

  /// No description provided for @notificationRelationshipRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} sent you a relationship request'**
  String notificationRelationshipRequest(String name);

  /// No description provided for @notificationRelationshipChange.
  ///
  /// In en, this message translates to:
  /// **'{name} requested a relationship change'**
  String notificationRelationshipChange(String name);

  /// No description provided for @notificationRelationshipAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your relationship'**
  String notificationRelationshipAccepted(String name);

  /// No description provided for @notificationRelationshipDeclined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined your request'**
  String notificationRelationshipDeclined(String name);

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get appearanceDark;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow device settings'**
  String get appearanceSystem;

  /// No description provided for @entranceTitle.
  ///
  /// In en, this message translates to:
  /// **'Room entrances'**
  String get entranceTitle;

  /// No description provided for @entranceHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what everyone sees when you enter a room. Tap a style to preview it. Off hides your own entrance.'**
  String get entranceHint;

  /// No description provided for @entranceNova.
  ///
  /// In en, this message translates to:
  /// **'Nova'**
  String get entranceNova;

  /// No description provided for @entranceRoyal.
  ///
  /// In en, this message translates to:
  /// **'Royal'**
  String get entranceRoyal;

  /// No description provided for @entrancePulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get entrancePulse;

  /// No description provided for @entranceOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get entranceOff;

  /// No description provided for @entranceYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get entranceYou;

  /// No description provided for @entranceJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined the room'**
  String get entranceJoined;

  /// No description provided for @roomChatFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Show messages'**
  String get roomChatFilterTitle;

  /// No description provided for @roomChatFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All messages'**
  String get roomChatFilterAll;

  /// No description provided for @roomChatFilterMe.
  ///
  /// In en, this message translates to:
  /// **'My messages'**
  String get roomChatFilterMe;

  /// No description provided for @roomChatFilterGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get roomChatFilterGifts;

  /// No description provided for @roomChatFilterActivity.
  ///
  /// In en, this message translates to:
  /// **'Room activity'**
  String get roomChatFilterActivity;

  /// No description provided for @roomChatFilterPerson.
  ///
  /// In en, this message translates to:
  /// **'One person'**
  String get roomChatFilterPerson;

  /// No description provided for @roomChatFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages in this view yet.'**
  String get roomChatFilterEmpty;

  /// No description provided for @roomProfileViewFull.
  ///
  /// In en, this message translates to:
  /// **'View full profile'**
  String get roomProfileViewFull;

  /// No description provided for @roomSeatCount.
  ///
  /// In en, this message translates to:
  /// **'Number of seats'**
  String get roomSeatCount;

  /// No description provided for @roomSeatCountOption.
  ///
  /// In en, this message translates to:
  /// **'{count} seats'**
  String roomSeatCountOption(int count);

  /// No description provided for @roomSeatCountHint.
  ///
  /// In en, this message translates to:
  /// **'Choosing fewer seats moves people in removed seats to the audience. They stay in the room.'**
  String get roomSeatCountHint;

  /// No description provided for @roomKickInstant.
  ///
  /// In en, this message translates to:
  /// **'Remove now · can return immediately'**
  String get roomKickInstant;

  /// No description provided for @roomKickHour.
  ///
  /// In en, this message translates to:
  /// **'Remove for 1 hour'**
  String get roomKickHour;

  /// No description provided for @roomKickDay.
  ///
  /// In en, this message translates to:
  /// **'Remove for 24 hours'**
  String get roomKickDay;

  /// No description provided for @roomKickDuration.
  ///
  /// In en, this message translates to:
  /// **'Choose removal duration'**
  String get roomKickDuration;

  /// No description provided for @roomYouWereRemoved.
  ///
  /// In en, this message translates to:
  /// **'You were removed from this room.'**
  String get roomYouWereRemoved;

  /// No description provided for @roomGamesManagersOnly.
  ///
  /// In en, this message translates to:
  /// **'The owner or a moderator chooses the game. You can join or watch a game here once it opens.'**
  String get roomGamesManagersOnly;

  /// No description provided for @roomInviteMembership.
  ///
  /// In en, this message translates to:
  /// **'Invite to room membership'**
  String get roomInviteMembership;

  /// No description provided for @roomMembershipInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Membership invitation sent'**
  String get roomMembershipInviteSent;

  /// No description provided for @roomMembershipInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Room membership invitation'**
  String get roomMembershipInviteTitle;

  /// No description provided for @roomMembershipInviteBody.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to become a member of {room}. Your membership stays when you leave the room.'**
  String roomMembershipInviteBody(String name, String room);

  /// No description provided for @roomActivityFavorite.
  ///
  /// In en, this message translates to:
  /// **'{name} liked {room} 💗'**
  String roomActivityFavorite(String name, String room);

  /// No description provided for @roomActivityMembershipRequested.
  ///
  /// In en, this message translates to:
  /// **'{name} requested membership in {room}'**
  String roomActivityMembershipRequested(String name, String room);

  /// No description provided for @roomActivityMembershipInvited.
  ///
  /// In en, this message translates to:
  /// **'{name} invited {target} to become a room member'**
  String roomActivityMembershipInvited(String name, String target);

  /// No description provided for @roomActivityMembershipAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} is now a member of {room}'**
  String roomActivityMembershipAccepted(String name, String room);

  /// No description provided for @roomMembershipDeclined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined the membership request for {room}'**
  String roomMembershipDeclined(String name, String room);

  /// No description provided for @notificationRelationshipEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} ended your connection'**
  String notificationRelationshipEnded(String name);

  /// No description provided for @roomLeaveSeatConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this seat?'**
  String get roomLeaveSeatConfirmTitle;

  /// No description provided for @roomLeaveSeatConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You will move to the audience. You will stay in the room and keep your membership.'**
  String get roomLeaveSeatConfirmBody;

  /// No description provided for @roomLockMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Lock seat microphone'**
  String get roomLockMicrophone;

  /// No description provided for @roomUnlockMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Unlock seat microphone'**
  String get roomUnlockMicrophone;

  /// No description provided for @roomMicrophoneLocked.
  ///
  /// In en, this message translates to:
  /// **'Mic locked'**
  String get roomMicrophoneLocked;

  /// No description provided for @roomMicrophoneLockedBody.
  ///
  /// In en, this message translates to:
  /// **'A room manager has locked your microphone.'**
  String get roomMicrophoneLockedBody;

  /// No description provided for @roomTakeSeatForMic.
  ///
  /// In en, this message translates to:
  /// **'Take a seat before using your microphone.'**
  String get roomTakeSeatForMic;

  /// No description provided for @roomCopyId.
  ///
  /// In en, this message translates to:
  /// **'Copy room ID'**
  String get roomCopyId;

  /// No description provided for @roomIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Room ID copied'**
  String get roomIdCopied;

  /// No description provided for @roomJoinRequestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Membership request declined'**
  String get roomJoinRequestDeclined;

  /// No description provided for @roomJoinRequestDeclinedBody.
  ///
  /// In en, this message translates to:
  /// **'The room managers declined your request. You can send a new request.'**
  String get roomJoinRequestDeclinedBody;

  /// No description provided for @roomJoinRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Membership accepted'**
  String get roomJoinRequestAccepted;

  /// No description provided for @roomMembershipStatus.
  ///
  /// In en, this message translates to:
  /// **'Your membership status'**
  String get roomMembershipStatus;

  /// No description provided for @roomRequestMembership.
  ///
  /// In en, this message translates to:
  /// **'Request membership'**
  String get roomRequestMembership;

  /// No description provided for @giftRecipientSelf.
  ///
  /// In en, this message translates to:
  /// **'Myself'**
  String get giftRecipientSelf;

  /// No description provided for @giftInsufficientGold.
  ///
  /// In en, this message translates to:
  /// **'Not enough Gold for this gift.'**
  String get giftInsufficientGold;

  /// No description provided for @giftSelfChargeNotice.
  ///
  /// In en, this message translates to:
  /// **'A gift to yourself deducts its Gold value and credits it back. Your final balance stays unchanged.'**
  String get giftSelfChargeNotice;

  /// No description provided for @dailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily missions'**
  String get dailyTitle;

  /// No description provided for @dailySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play together. Earn something every day.'**
  String get dailySubtitle;

  /// No description provided for @dailyCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in today'**
  String get dailyCheckIn;

  /// No description provided for @dailyPlayGame.
  ///
  /// In en, this message translates to:
  /// **'Complete a game'**
  String get dailyPlayGame;

  /// No description provided for @dailyPlayThree.
  ///
  /// In en, this message translates to:
  /// **'Daily game challenge'**
  String get dailyPlayThree;

  /// No description provided for @dailyClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get dailyClaim;

  /// No description provided for @dailyClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get dailyClaimed;

  /// No description provided for @dailyInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get dailyInProgress;

  /// No description provided for @dailyStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get dailyStreak;

  /// No description provided for @dailyReset.
  ///
  /// In en, this message translates to:
  /// **'Next reset'**
  String get dailyReset;

  /// No description provided for @dailyRewardClaimed.
  ///
  /// In en, this message translates to:
  /// **'Gold added to your balance!'**
  String get dailyRewardClaimed;

  /// No description provided for @homeFriendsQuick.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get homeFriendsQuick;

  /// No description provided for @dailyLoginRewardTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily login reward'**
  String get dailyLoginRewardTitle;

  /// No description provided for @dailyLoginRewardAdded.
  ///
  /// In en, this message translates to:
  /// **'{gold} Gold added to your balance'**
  String dailyLoginRewardAdded(int gold);

  /// No description provided for @dailyLoginRewardStreak.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day in a row} other{{days} days in a row}}'**
  String dailyLoginRewardStreak(int days);

  /// No description provided for @dailyLoginRewardDone.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get dailyLoginRewardDone;

  /// No description provided for @dailyRules.
  ///
  /// In en, this message translates to:
  /// **'Complete online games and take a turn to make progress. Daily missions reset together at 00:00 UTC.'**
  String get dailyRules;

  /// No description provided for @dailyEmpty.
  ///
  /// In en, this message translates to:
  /// **'New missions will appear here soon.'**
  String get dailyEmpty;

  /// No description provided for @cosmeticsTitle.
  ///
  /// In en, this message translates to:
  /// **'My collection'**
  String get cosmeticsTitle;

  /// No description provided for @cosmeticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frames earned through your adventures.'**
  String get cosmeticsSubtitle;

  /// No description provided for @cosmeticsEquip.
  ///
  /// In en, this message translates to:
  /// **'Use frame'**
  String get cosmeticsEquip;

  /// No description provided for @cosmeticsEquipped.
  ///
  /// In en, this message translates to:
  /// **'Equipped'**
  String get cosmeticsEquipped;

  /// No description provided for @cosmeticsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove frame'**
  String get cosmeticsRemove;

  /// No description provided for @cosmeticsLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get cosmeticsLocked;

  /// No description provided for @cosmeticsCheckIns.
  ///
  /// In en, this message translates to:
  /// **'Check-in days'**
  String get cosmeticsCheckIns;

  /// No description provided for @cosmeticsGames.
  ///
  /// In en, this message translates to:
  /// **'Completed games'**
  String get cosmeticsGames;

  /// No description provided for @cosmeticsFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get cosmeticsFriends;

  /// No description provided for @cosmeticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'New collectibles are on the way.'**
  String get cosmeticsEmpty;

  /// No description provided for @cosmeticsSaved.
  ///
  /// In en, this message translates to:
  /// **'Your avatar frame is updated.'**
  String get cosmeticsSaved;

  /// No description provided for @groupNew.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupNew;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get groupCreate;

  /// No description provided for @groupSelectFriends.
  ///
  /// In en, this message translates to:
  /// **'Choose friends for your group'**
  String get groupSelectFriends;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupMembers;

  /// No description provided for @groupOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get groupOwner;

  /// No description provided for @groupRename.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get groupRename;

  /// No description provided for @groupAddMembers.
  ///
  /// In en, this message translates to:
  /// **'Add friends'**
  String get groupAddMembers;

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @groupRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get groupRemove;

  /// No description provided for @groupLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave this conversation? If you own the group, ownership passes to the earliest remaining member.'**
  String get groupLeaveConfirm;

  /// No description provided for @groupRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this member from the conversation?'**
  String get groupRemoveConfirm;

  /// No description provided for @groupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This conversation is unavailable or you are no longer a member.'**
  String get groupUnavailable;

  /// No description provided for @groupSendError.
  ///
  /// In en, this message translates to:
  /// **'Message not sent. Your text is saved—please try again.'**
  String get groupSendError;

  /// No description provided for @groupFriendsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add friends first to start a group conversation.'**
  String get groupFriendsEmpty;

  /// No description provided for @groupAddedNotification.
  ///
  /// In en, this message translates to:
  /// **'added you to a group'**
  String get groupAddedNotification;

  /// No description provided for @groupMessageNotification.
  ///
  /// In en, this message translates to:
  /// **'sent a group message'**
  String get groupMessageNotification;

  /// No description provided for @engagementRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get engagementRetry;

  /// No description provided for @engagementSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get engagementSave;

  /// No description provided for @engagementConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get engagementConfirm;

  /// No description provided for @roomTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Room experience'**
  String get roomTypeTitle;

  /// No description provided for @roomTypeNormal.
  ///
  /// In en, this message translates to:
  /// **'Social room'**
  String get roomTypeNormal;

  /// No description provided for @roomTypeNormalBody.
  ///
  /// In en, this message translates to:
  /// **'Chat, games and music with friends.'**
  String get roomTypeNormalBody;

  /// No description provided for @roomTypeWedding.
  ///
  /// In en, this message translates to:
  /// **'Wedding'**
  String get roomTypeWedding;

  /// No description provided for @roomTypeWeddingBody.
  ///
  /// In en, this message translates to:
  /// **'A rings theme, bride and groom seats, and space for guests.'**
  String get roomTypeWeddingBody;

  /// No description provided for @roomTypeCinema.
  ///
  /// In en, this message translates to:
  /// **'Cinema'**
  String get roomTypeCinema;

  /// No description provided for @roomTypeCinemaBody.
  ///
  /// In en, this message translates to:
  /// **'Watch YouTube together with the screen above the audience.'**
  String get roomTypeCinemaBody;

  /// No description provided for @roomWeddingTitle.
  ///
  /// In en, this message translates to:
  /// **'Together, in the spotlight'**
  String get roomWeddingTitle;

  /// No description provided for @roomWeddingGroom.
  ///
  /// In en, this message translates to:
  /// **'Groom'**
  String get roomWeddingGroom;

  /// No description provided for @roomWeddingBride.
  ///
  /// In en, this message translates to:
  /// **'Bride'**
  String get roomWeddingBride;

  /// No description provided for @roomWeddingManage.
  ///
  /// In en, this message translates to:
  /// **'Choose bride & groom'**
  String get roomWeddingManage;

  /// No description provided for @roomWeddingUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Not assigned'**
  String get roomWeddingUnassigned;

  /// No description provided for @roomWeddingReserved.
  ///
  /// In en, this message translates to:
  /// **'This seat is reserved for the assigned bride or groom.'**
  String get roomWeddingReserved;

  /// No description provided for @roomWeddingHint.
  ///
  /// In en, this message translates to:
  /// **'Room managers choose the couple. Each person takes their own seat when ready.'**
  String get roomWeddingHint;

  /// No description provided for @roomCinemaScreen.
  ///
  /// In en, this message translates to:
  /// **'Now showing'**
  String get roomCinemaScreen;

  /// No description provided for @roomCinemaEmpty.
  ///
  /// In en, this message translates to:
  /// **'The screen is ready for your next watch party.'**
  String get roomCinemaEmpty;

  /// No description provided for @roomCinemaChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a YouTube video'**
  String get roomCinemaChoose;

  /// No description provided for @roomYoutubeSync.
  ///
  /// In en, this message translates to:
  /// **'Sync with room'**
  String get roomYoutubeSync;

  /// No description provided for @roomYoutubePlayback.
  ///
  /// In en, this message translates to:
  /// **'Room playback'**
  String get roomYoutubePlayback;

  /// No description provided for @roomYoutubePlayHint.
  ///
  /// In en, this message translates to:
  /// **'If playback does not start, tap Play on the video to join.'**
  String get roomYoutubePlayHint;

  /// No description provided for @roomYoutubeSharedHint.
  ///
  /// In en, this message translates to:
  /// **'Owner playback controls are shared with everyone in the room.'**
  String get roomYoutubeSharedHint;

  /// No description provided for @roomTypeCourtroom.
  ///
  /// In en, this message translates to:
  /// **'Courtroom'**
  String get roomTypeCourtroom;

  /// No description provided for @roomTypeCourtroomBody.
  ///
  /// In en, this message translates to:
  /// **'A judge, two lawyers, a defendant, a witness and audience seats.'**
  String get roomTypeCourtroomBody;

  /// No description provided for @roomCourtJudge.
  ///
  /// In en, this message translates to:
  /// **'Judge'**
  String get roomCourtJudge;

  /// No description provided for @roomCourtLawyerOne.
  ///
  /// In en, this message translates to:
  /// **'Claimant’s lawyer'**
  String get roomCourtLawyerOne;

  /// No description provided for @roomCourtLawyerTwo.
  ///
  /// In en, this message translates to:
  /// **'Defense lawyer'**
  String get roomCourtLawyerTwo;

  /// No description provided for @roomCourtDefendant.
  ///
  /// In en, this message translates to:
  /// **'Defendant'**
  String get roomCourtDefendant;

  /// No description provided for @roomCourtClaimant.
  ///
  /// In en, this message translates to:
  /// **'Claimant'**
  String get roomCourtClaimant;

  /// No description provided for @roomCourtWitness.
  ///
  /// In en, this message translates to:
  /// **'Witness'**
  String get roomCourtWitness;

  /// No description provided for @roomCourtAudience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get roomCourtAudience;

  /// No description provided for @roomCourtManage.
  ///
  /// In en, this message translates to:
  /// **'Assign courtroom roles'**
  String get roomCourtManage;

  /// No description provided for @roomCourtUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get roomCourtUnassigned;

  /// No description provided for @roomCourtReserved.
  ///
  /// In en, this message translates to:
  /// **'This seat is reserved for its assigned courtroom participant.'**
  String get roomCourtReserved;

  /// No description provided for @roomCourtRolesBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a different person in the room for each role. Participants take their own seats.'**
  String get roomCourtRolesBody;

  /// No description provided for @roomSettingsTabDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get roomSettingsTabDetails;

  /// No description provided for @roomSettingsTabLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get roomSettingsTabLayout;

  /// No description provided for @roomSettingsTabAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get roomSettingsTabAccess;

  /// No description provided for @roomSettingsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get roomSettingsSaving;

  /// No description provided for @roomSettingsLockHint.
  ///
  /// In en, this message translates to:
  /// **'Prevent new visitors from entering.'**
  String get roomSettingsLockHint;

  /// No description provided for @roomSettingsNoPin.
  ///
  /// In en, this message translates to:
  /// **'No PIN set'**
  String get roomSettingsNoPin;

  /// No description provided for @roomSettingsWorking.
  ///
  /// In en, this message translates to:
  /// **'Applying change…'**
  String get roomSettingsWorking;

  /// No description provided for @privacyOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Show online status'**
  String get privacyOnlineTitle;

  /// No description provided for @privacyOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Let others see when you are online. When off, you appear offline on your profile and friends lists.'**
  String get privacyOnlineHint;

  /// No description provided for @friendsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get friendsFilterAll;

  /// No description provided for @friendsFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No friends match this filter'**
  String get friendsFilterEmpty;

  /// No description provided for @roomSeatReaction.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get roomSeatReaction;

  /// No description provided for @roomReactionTakeSeat.
  ///
  /// In en, this message translates to:
  /// **'Take a seat to use a seat reaction'**
  String get roomReactionTakeSeat;

  /// No description provided for @roomCelebrationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Gifts & effects'**
  String get roomCelebrationsTitle;

  /// No description provided for @roomBattleTitle.
  ///
  /// In en, this message translates to:
  /// **'Team challenge'**
  String get roomBattleTitle;

  /// No description provided for @roomBattleTeamA.
  ///
  /// In en, this message translates to:
  /// **'Team A'**
  String get roomBattleTeamA;

  /// No description provided for @roomBattleTeamB.
  ///
  /// In en, this message translates to:
  /// **'Team B'**
  String get roomBattleTeamB;

  /// No description provided for @roomBattleStart.
  ///
  /// In en, this message translates to:
  /// **'Start challenge'**
  String get roomBattleStart;

  /// No description provided for @roomBattleStop.
  ///
  /// In en, this message translates to:
  /// **'End challenge'**
  String get roomBattleStop;

  /// No description provided for @roomBattleDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get roomBattleDuration;

  /// No description provided for @roomBattleHelp.
  ///
  /// In en, this message translates to:
  /// **'Gifts to team members add their Gold value to the team score. Self-gifts do not count. Scores do not award or deduct extra Gold.'**
  String get roomBattleHelp;

  /// No description provided for @roomBattleSelectTeams.
  ///
  /// In en, this message translates to:
  /// **'Choose 1–5 different people for each team.'**
  String get roomBattleSelectTeams;

  /// No description provided for @roomBattleFinished.
  ///
  /// In en, this message translates to:
  /// **'Challenge finished'**
  String get roomBattleFinished;

  /// No description provided for @roomBattleTie.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get roomBattleTie;

  /// No description provided for @roomBattleDuration1.
  ///
  /// In en, this message translates to:
  /// **'1 minute'**
  String get roomBattleDuration1;

  /// No description provided for @roomBattleDuration3.
  ///
  /// In en, this message translates to:
  /// **'3 minutes'**
  String get roomBattleDuration3;

  /// No description provided for @roomBattleDuration5.
  ///
  /// In en, this message translates to:
  /// **'5 minutes'**
  String get roomBattleDuration5;

  /// No description provided for @roomBattleDuration10.
  ///
  /// In en, this message translates to:
  /// **'10 minutes'**
  String get roomBattleDuration10;

  /// No description provided for @roomMusicUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload song'**
  String get roomMusicUploadTitle;

  /// No description provided for @roomMusicChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose audio or video'**
  String get roomMusicChooseFile;

  /// No description provided for @roomMusicUploadHint.
  ///
  /// In en, this message translates to:
  /// **'MP3, M4A, AAC, OGG, WAV, MP4, MOV or WebM. Up to 24 MB. Video clips up to 20 minutes are converted to MP3.'**
  String get roomMusicUploadHint;

  /// No description provided for @roomMusicSongTitle.
  ///
  /// In en, this message translates to:
  /// **'Song title'**
  String get roomMusicSongTitle;

  /// No description provided for @roomMusicArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist (optional)'**
  String get roomMusicArtist;

  /// No description provided for @roomMusicTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a song title'**
  String get roomMusicTitleRequired;

  /// No description provided for @roomMusicUploadSize.
  ///
  /// In en, this message translates to:
  /// **'Choose a file between 1 byte and 24 MB.'**
  String get roomMusicUploadSize;

  /// No description provided for @roomMusicUploadType.
  ///
  /// In en, this message translates to:
  /// **'Choose a supported audio or video file.'**
  String get roomMusicUploadType;

  /// No description provided for @roomMusicUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload this file. Try again.'**
  String get roomMusicUploadFailed;

  /// No description provided for @roomMusicUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get roomMusicUploading;

  /// No description provided for @roomMusicUploadDenied.
  ///
  /// In en, this message translates to:
  /// **'Only the room owner and moderators can upload music.'**
  String get roomMusicUploadDenied;

  /// No description provided for @roomMusicUploadReady.
  ///
  /// In en, this message translates to:
  /// **'Song added to the room playlist'**
  String get roomMusicUploadReady;

  /// No description provided for @roomMusicConversionQueued.
  ///
  /// In en, this message translates to:
  /// **'Video added. Audio conversion will start shortly.'**
  String get roomMusicConversionQueued;

  /// No description provided for @roomMusicConverting.
  ///
  /// In en, this message translates to:
  /// **'Converting video to MP3…'**
  String get roomMusicConverting;

  /// No description provided for @roomMusicVideoNoAudio.
  ///
  /// In en, this message translates to:
  /// **'This video has no audio track.'**
  String get roomMusicVideoNoAudio;

  /// No description provided for @roomMusicVideoTooLong.
  ///
  /// In en, this message translates to:
  /// **'Choose a video no longer than 20 minutes.'**
  String get roomMusicVideoTooLong;

  /// No description provided for @roomMusicConversionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t convert this video. Try another file.'**
  String get roomMusicConversionFailed;

  /// No description provided for @roomMusicConversionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video conversion is temporarily unavailable. You can upload an audio file.'**
  String get roomMusicConversionUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
