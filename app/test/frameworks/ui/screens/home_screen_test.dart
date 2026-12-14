import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/account_state.dart';

import '../../../support/home_screen_driver.dart';
import '../../../support/home_view_driver.dart';
import '../../../support/wallet_json_mother.dart';

void main() {
  group('RN-COM-110', () {
    testWidgets('should_show_the_home_in_english_when_chosen_in_settings', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerChoosesInTheSettings(AppLanguage.en);

      // Assert
      home.thenTheHomeIsInEnglish();
    });
  });

  group('NAV-01', () {
    testWidgets('should_show_the_suite_settings_and_four_cards_when_it_loads', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheHomeShows([
        'Hexa Lines',
        'Hexa Fit',
        'Hexa Sort',
        'Hexa Merge',
      ]);
    });

    testWidgets('should_start_a_new_game_when_hexa_lines_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsHexaLines();

      // Assert
      home.thenANewHexaLinesGameIsShown();
    });

    testWidgets('should_start_a_new_game_when_hexa_merge_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsHexaMerge();

      // Assert
      home.thenANewHexaMergeGameIsShown();
    });

    testWidgets('should_open_the_level_selection_when_hexa_fit_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsHexaFit();

      // Assert
      home.thenTheLevelSelectionIsTitled('Hexa Fit');
    });

    testWidgets('should_open_the_level_selection_when_hexa_sort_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsHexaSort();

      // Assert
      home.thenTheLevelSelectionIsTitled('Hexa Sort');
    });

    testWidgets('should_open_the_settings_when_its_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsSettings();

      // Assert
      home.thenTheSettingsAreShown('Ajustes');
    });

    testWidgets('should_come_back_home_when_back_is_tapped_on_the_settings', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);
      await home.whenThePlayerTapsSettings();

      // Act
      await home.whenThePlayerGoesBack();

      // Assert
      home.thenTheHomeIsShown();
    });

    testWidgets('should_come_back_home_when_back_is_tapped_on_the_levels', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)..givenThePlayerOpenedHexaFit();

      // Act
      await home.whenThePlayerGoesBack();

      // Assert
      home
        ..thenTheHomeIsShown()
        ..thenNoOtherScreenIsShown();
    });

    testWidgets('should_open_one_game_when_a_card_is_tapped_twice_in_a_row', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerTapsHexaLinesTwiceInARow();

      // Assert
      home.thenOnlyOneGameWasOpened();
    });

    testWidgets('should_say_new_on_every_card_when_nothing_was_played', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenEveryFooterSays('Nuevo');
    });

    testWidgets('should_show_the_record_grouped_when_hexa_lines_has_one', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)..givenARecordOf(12850);

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheRecordIsShown('Récord 12\u00A0850', others: 'Nuevo');
    });

    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en')
          ..givenARecordOf(12850);

        // Act
        await home.whenTheAppOpens();

        // Assert
        home
          ..thenTheHomeIsInEnglish()
          ..thenTheRecordIsShown('Best 12,850', others: 'New');
      },
    );
  });

  group('D-155', () {
    testWidgets('should_show_a_new_record_when_the_player_comes_back_home', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
        ..givenThePlayerOpenedHexaFit()
        ..givenARecordWasSavedMeanwhile(320);

      // Act
      await home.whenThePlayerGoesBack();

      // Assert
      home.thenTheRecordIsShown('Récord 320', others: 'Nuevo');
    });

    for (final (score, grouped) in [
      (0, '0'),
      (999, '999'),
      (1000, '1\u00A0000'),
      (1000000, '1\u00A0000\u00A0000'),
    ]) {
      testWidgets('should_group_the_thousands_in_spanish_when_the_record_is_'
          '$score', (tester) async {
        // Arrange
        final home = HomeViewDriver(tester)..givenARecordOf(score);

        // Act
        await home.whenItIsShown();

        // Assert
        home.thenTheFooterSays('Récord $grouped');
      });
    }

    for (final (score, grouped) in [
      (0, '0'),
      (999, '999'),
      (1000, '1,000'),
      (1000000, '1,000,000'),
    ]) {
      testWidgets('should_group_the_thousands_in_english_when_the_record_is_'
          '$score', (tester) async {
        // Arrange
        final home = HomeViewDriver(tester)
          ..givenTheDeviceLanguageIs('en')
          ..givenARecordOf(score);

        // Act
        await home.whenItIsShown();

        // Assert
        home.thenTheFooterSays('Best $grouped');
      });
    }
  });

  group('NAV-01 · 360 dp', () {
    for (final code in const ['es', 'en']) {
      testWidgets(
        'should_fit_without_overflow_when_the_screen_is_360_wide_in_$code',
        (tester) async {
          // Arrange
          final home = HomeScreenDriver(tester)
            ..givenTheDeviceLanguageIs(code)
            ..givenAScreenOf(const Size(360, 640));

          // Act
          await home.whenThePlayerScrollsToTheEnd();

          // Assert
          home.thenEveryCardFitsTheWidth();
        },
      );
    }

    testWidgets('should_give_both_cards_of_a_row_the_same_height_when_shown', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenAScreenOf(const Size(360, 640));

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheCardsOfARowAreEquallyTall();
    });
  });

  group('RNF-03', () {
    testWidgets(
      'should_show_and_play_a_fifth_game_when_its_card_is_registered',
      (tester) async {
        // Arrange
        final home = HomeViewDriver(tester)..givenAFifthGame();

        // Act
        await home.whenThePlayerTapsTheFifthCard();

        // Assert
        home.thenItAsked(['new hexa-fill']);
      },
    );
  });

  group('DIS-11', () {
    testWidgets('should_say_continue_when_the_game_is_saved', (tester) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenASavedGame();

      // Act
      await home.whenThePlayerTapsTheCard();

      // Assert
      home.thenItAsked(['continue hexa-lines']);
    });

    testWidgets('should_offer_a_new_game_in_the_menu_when_the_game_is_saved', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenASavedGame();

      // Act
      await home.whenThePlayerChoosesANewGame();

      // Assert
      home.thenItAsked(['new hexa-lines']);
    });

    testWidgets('should_only_close_the_menu_when_the_card_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenASavedGame();

      // Act
      await home.whenThePlayerClosesTheMenuByTappingTheCard();

      // Assert
      home.thenItAsked([]);
    });
  });

  group('RN-COM-34 · loading', () {
    testWidgets('should_open_nothing_when_tapped_before_the_cards_are_read', (
      tester,
    ) async {
      // Arrange: no card state yet, so a saved game is not known of.
      final home = HomeViewDriver(tester);

      // Act
      await home.whenThePlayerTapsTheCard();

      // Assert
      home.thenItAsked([]);
    });
  });

  group('RN-COM-81', () {
    testWidgets(
      'should_start_as_guest_with_all_four_games_available_when_not_signed_in',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester);

        // Act
        await home.whenTheAppOpens();

        // Assert
        await home.thenTheActiveProfileIsGuest();
        home.thenTheHomeShows([
          'Hexa Lines',
          'Hexa Fit',
          'Hexa Sort',
          'Hexa Merge',
        ]);
      },
    );
  });

  group('RN-COM-34', () {
    testWidgets('should_offer_to_continue_when_a_game_was_left_unfinished', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
          .givenAnUnfinishedHexaMergeGame(score: 300);

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheHexaMergeFooterSays('Continuar');
    });

    testWidgets('should_resume_the_game_paused_when_its_card_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
          .givenAnUnfinishedHexaMergeGame(score: 300);

      // Act
      await home.whenThePlayerTapsHexaMerge();

      // Assert
      home.thenTheGameIsShownPaused('300');
    });
  });

  group('D-221', () {
    testWidgets('should_keep_the_record_when_a_new_game_replaces_it', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
          .givenAnUnfinishedHexaMergeGame(score: 300);

      // Act
      await home.whenThePlayerAsksForANewHexaMergeGame();

      // Assert
      home.thenAGameIsBeingPlayed();
      await home.thenTheHexaMergeRecordIs(300);
    });
  });

  group('D-222', () {
    testWidgets('should_go_home_with_a_notice_when_the_game_is_damaged', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester).givenADamagedHexaMergeGame();

      // Act
      await home.whenThePlayerTapsHexaMerge();

      // Assert
      home
        ..thenTheHomeIsShown()
        ..thenTheNoticeSays('No pudimos abrir tu partida guardada.')
        ..thenTheHexaMergeFooterSays('Nuevo');
    });
  });

  group('RN-COM-34 · levels', () {
    testWidgets('should_resume_the_level_paused_when_its_card_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)..givenAnUnfinishedHexaSortLevel();

      // Act
      await home.whenThePlayerTapsHexaSort();

      // Assert
      home.thenAPausedGameIsShown();
    });
  });

  group('D-222 · afterwards', () {
    testWidgets('should_drop_the_notice_when_another_screen_is_opened', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
        ..givenADamagedHexaMergeGame()
        ..givenThePlayerOpenedHexaMerge();

      // Act
      await home.whenThePlayerOpensTheSettingsAndGoesBack();

      // Assert
      home.thenThereIsNoNotice();
    });
  });

  group('RN-COM-87', () {
    testWidgets(
      'should_show_the_expired_session_notice_on_home_when_sync_needs_sign_in',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester)..givenTheSessionExpired();

        // Act
        await home.whenTheAppOpens();

        // Assert
        home.thenTheExpiredSessionNoticeSays(
          'Tu sesión venció. Inicia sesión para sincronizar.',
        );
      },
    );

    testWidgets(
      'should_open_sign_in_from_home_when_expired_session_notice_is_tapped',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester)..givenTheSessionExpired();

        // Act
        await home.whenThePlayerTapsTheExpiredSessionNotice();

        // Assert
        home.thenTheAccountScreenIsShown();
      },
    );

    testWidgets('should_not_show_the_expired_session_notice_during_a_game', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)..givenTheSessionExpired();

      // Act
      await home.whenThePlayerTapsHexaLines();

      // Assert
      home
        ..thenAGameIsBeingPlayed()
        ..thenThereIsNoExpiredSessionNotice();
    });
  });

  group('NAV-06', () {
    testWidgets(
      'should_open_on_the_create_tab_when_the_guest_asks_to_create_an_account',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester);

        // Act
        await home.whenThePlayerAsksToCreateAnAccountInTheSettings();

        // Assert
        home.thenTheAccountScreenIsOn(AccountMode.create);
      },
    );

    testWidgets(
      'should_open_on_the_sign_in_tab_when_the_guest_asks_to_sign_in',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester);

        // Act
        await home.whenThePlayerAsksToSignInInTheSettings();

        // Assert
        home.thenTheAccountScreenIsOn(AccountMode.signIn);
      },
    );
  });

  group('SEC-MOB-04', () {
    testWidgets(
      'should_clear_token_and_navigate_to_login_when_api_returns_401',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester)..givenTheApiReturns401ForSync();
        await home.whenTheAppOpens();
        home
          ..thenTheSessionTokenIsCleared()
          ..thenTheExpiredSessionNoticeSays(
            'Tu sesión venció. Inicia sesión para sincronizar.',
          );

        // Act
        await home.whenThePlayerTapsTheExpiredSessionNotice();

        // Assert
        home.thenTheAccountScreenIsShown();
      },
    );
  });

  group('D-154', () {
    testWidgets('should_open_the_leaderboard_when_the_player_taps_its_button', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester);

      // Act
      await home.whenThePlayerOpensTheLeaderboard();

      // Assert
      home.thenTheLeaderboardIsOpen('Clasificación · Hexágonos');
    });
  });

  group('RN-TOP-34', () {
    testWidgets(
      'should_say_not_available_when_there_is_no_level_for_the_shape',
      (tester) async {
        // Arrange
        final home = HomeViewDriver(tester)
          ..givenTheGameHasNoLevelsForTheShape();

        // Act
        await home.whenItIsShown();

        // Assert
        home.thenTheFooterSays('No disponible con esta figura');
      },
    );

    testWidgets('should_say_it_in_english_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheGameHasNoLevelsForTheShape();

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheFooterSays('Not available with this shape');
    });

    testWidgets('should_open_nothing_when_an_unavailable_card_is_tapped', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenTheGameHasNoLevelsForTheShape();

      // Act
      await home.whenThePlayerTapsTheCard();

      // Assert
      home.thenItAsked(const []);
    });
  });

  group('TND-01', () {
    testWidgets('should_open_the_shop_when_the_player_taps_the_shop_button', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester);

      // Act
      await home.whenThePlayerTapsTheShopButton();

      // Assert
      home.thenItAsked(['shop']);
    });
  });

  group('RN-ECO-40', () {
    testWidgets(
      'should_show_the_starting_gift_when_a_new_guest_opens_the_app',
      (tester) async {
        // Arrange
        final home = HomeScreenDriver(tester);

        // Act
        await home.whenTheAppOpens();

        // Assert
        home.thenTheJarCounterShows('50');
      },
    );

    testWidgets('should_count_the_record_and_the_spends_when_the_app_opens', (
      tester,
    ) async {
      // Arrange: with app/assets/economy/economy.json, 50 of the starting
      // gift + 12 for a Lines record of 12 850 (divisor 1000), less 35.
      final home = HomeScreenDriver(tester)
          .givenARecordOf(12850)
          .givenTheGuestSpent(
            SpendEntryMother.powerPaid('lines-bomb', jars: 35),
          );

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheJarCounterShows('27');
    });

    testWidgets('should_say_how_many_jars_when_a_screen_reader_reads_it', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester).givenTheBalanceIs(1340);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheJarCounterShows(
        '1\u00A0340',
        spoken: '1\u00A0340 tarros de miel',
      );
    });

    testWidgets('should_show_no_counter_when_the_wallet_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester).givenTheWalletCannotBeRead();

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenThereIsNoJarCounter();
    });
  });

  group('RN-ECO-40 · sync', () {
    testWidgets(
      'should_show_the_balance_of_the_server_when_a_sync_ends_on_the_home',
      (tester) async {
        // Arrange: E-TND-3. Before the sync, 50 of the starting gift less
        // 60 and 40; the server rejects the first purchase, keeps the
        // second and computed 134 earned.
        final home = HomeScreenDriver(tester)
            .givenTheAccountSpentWithoutSyncing(
              WalletJsonMother.tndThreeEntries(),
            )
            .givenTheApiAnswers(WalletJsonMother.tndThreeResult());

        // Act
        await home.whenTheAppOpensAndSyncs();

        // Assert
        home
          ..thenTheJarCounterShows('94')
          ..thenThereIsNoNegativeBalanceNotice();
      },
    );
  });

  group('RN-ECO-41', () {
    testWidgets('should_explain_the_negative_balance_when_it_is_below_zero', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)
          .givenTheDeviceLanguageIs('en')
          .givenTheBalanceIs(-15);

      // Act
      await home.whenItIsShown();

      // Assert
      home
        ..thenTheJarCounterExplains(
          '-15',
          spoken:
              "-15 honey jars. Your balance is negative: you can't spend "
              'honey until it is 0 or more again.',
        )
        ..thenTheNegativeBalanceNoticeSays(
          "Your balance is negative: you can't spend honey until it is 0 or "
          'more again.',
        );
    });

    testWidgets(
      'should_explain_the_negative_balance_in_spanish_when_a_screen_reader_reads_the_counter',
      (tester) async {
        // Arrange
        final home = HomeViewDriver(tester).givenTheBalanceIs(-1340);

        // Act
        await home.whenItIsShown();

        // Assert
        home.thenTheJarCounterExplains(
          '-1\u00A0340',
          spoken:
              '-1\u00A0340 tarros de miel. Tu saldo es negativo: no puedes '
              'gastar miel hasta que vuelva a ser 0 o más.',
        );
      },
    );

    testWidgets(
      'should_not_read_the_notice_twice_when_a_screen_reader_reads_the_home',
      (tester) async {
        // Arrange
        final home = HomeViewDriver(tester).givenTheBalanceIs(-15);

        // Act
        await home.whenItIsShown();

        // Assert
        home.thenTheNegativeBalanceNoticeIsNotHeardTwice();
      },
    );

    testWidgets('should_not_warn_when_the_balance_is_zero', (tester) async {
      // Arrange
      final home = HomeViewDriver(tester).givenTheBalanceIs(0);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheNegativeBalanceNoticeSays(null);
    });
  });

  group('RN-COM-114', () {
    testWidgets('should_keep_nothing_when_a_game_is_left_without_saving', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester).givenTheAppDoesNotSave();

      // Act
      await home.whenThePlayerPlaysLeavesTheAppAndGoesBack();

      // Assert
      home.thenTheHomeIsShown();
      await home.thenNothingWasKeptOnTheDevice();
    });
  });

  group('RN-ECO-37', () {
    testWidgets('should_not_sell_when_playing_without_saving', (tester) async {
      // Arrange
      final home = HomeScreenDriver(tester).givenTheAppDoesNotSave();

      // Act
      await home.whenThePlayerOpensTheShop();

      // Assert
      home.thenTheShopSaysItCannotBuy();
    });
  });

  group('WEB-01 · without-saving visible notice', () {
    testWidgets('should_show_without_saving_notice_when_running_in_memory', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester).givenWithoutSaving();

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheWithoutSavingNoticeIsShown();
    });

    testWidgets('should_hide_without_saving_notice_when_saving_is_active', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheWithoutSavingNoticeIsHidden();
    });

    testWidgets('should_hide_without_saving_notice_when_saving_is_active', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheWithoutSavingNoticeIsHidden();
    });
  });

  group('RN-TND-21', () {
    testWidgets('should_show_abi_beside_the_name_when_no_avatar_is_chosen', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenAbiIsBesideTheName();
    });

    testWidgets('should_show_the_avatar_beside_the_name_when_one_is_chosen', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenTheAvatarChosen();

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenTheChosenAvatarIsBesideTheName();
    });

    testWidgets('should_not_split_the_name_when_the_phone_is_narrow', (
      tester,
    ) async {
      // Arrange
      final home = HomeViewDriver(tester)..givenAPhoneWidth(360);

      // Act
      await home.whenItIsShown();

      // Assert
      home.thenNoWordOfTheNameIsSplit();
    });

    testWidgets('should_draw_the_kept_avatar_when_the_app_opens', (
      tester,
    ) async {
      // Arrange
      final home = HomeScreenDriver(tester)
        ..givenTheGuestSpent(SpendEntryMother.purchase('avatar-flor', jars: 40))
        ..givenThePlayerChoseTheAvatar('avatar-flor');

      // Act
      await home.whenTheAppOpens();

      // Assert
      home.thenTheAvatarDrawnIs('flor');
    });
  });
}
