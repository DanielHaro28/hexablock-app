import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';

import '../../../support/settings_screen_driver.dart';

void main() {
  group('RN-COM-110', () {
    testWidgets('should_open_in_spanish_when_the_device_is_in_spanish', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheTitleIs('Ajustes')
        ..thenTheSelectedLanguageIs(AppLanguage.es);
    });

    testWidgets('should_open_in_english_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheTitleIs('Settings')
        ..thenTheSelectedLanguageIs(AppLanguage.en);
    });

    testWidgets('should_open_in_english_when_the_device_is_in_french', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('fr');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheTitleIs('Settings')
        ..thenTheSelectedLanguageIs(AppLanguage.en);
    });

    testWidgets('should_change_every_text_when_the_player_picks_english', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.whenTheAppOpens();

      // Act
      await settings.whenThePlayerTapsTheChipOf(AppLanguage.en);

      // Assert
      settings
        ..thenTheAppSpeaks('en')
        ..thenTheTitleIs('Settings')
        ..thenTheSelectedLanguageIs(AppLanguage.en)
        ..thenTheSectionsAre(
          sound: 'SOUND',
          language: 'LANGUAGE',
          account: 'ACCOUNT',
        )
        ..thenTheAccountInvitesToSignIn(
          'Play without an account, or create one to save your progress in the cloud',
          'Sign in',
        )
        ..thenTheFooterSays('Version 1.0')
        ..thenNoSaveFailureIsShown();
    });

    testWidgets('should_change_every_text_when_the_player_picks_spanish', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');
      await settings.whenTheAppOpens();

      // Act
      await settings.whenThePlayerTapsTheChipOf(AppLanguage.es);

      // Assert
      settings
        ..thenTheAppSpeaks('es')
        ..thenTheTitleIs('Ajustes')
        ..thenTheSelectedLanguageIs(AppLanguage.es)
        ..thenTheSectionsAre(
          sound: 'SONIDO',
          language: 'IDIOMA',
          account: 'CUENTA',
        )
        ..thenTheFooterSays('Versión 1.0');
    });

    testWidgets('should_keep_the_chosen_language_when_the_app_opens_again', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.whenTheAppOpens();
      await settings.whenThePlayerTapsTheChipOf(AppLanguage.en);

      // Act
      await settings.whenTheAppOpensAgain();

      // Assert
      settings
        ..thenTheTitleIs('Settings')
        ..thenTheSelectedLanguageIs(AppLanguage.en);
    });

    testWidgets(
      'should_prefer_the_chosen_language_when_the_device_speaks_another',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en')
          ..givenThePlayerChose(AppLanguage.es);

        // Act
        await settings.whenTheAppOpens();

        // Assert
        settings
          ..thenTheTitleIs('Ajustes')
          ..thenTheSelectedLanguageIs(AppLanguage.es);
      },
    );

    testWidgets(
      'should_keep_the_language_and_say_it_when_the_change_cannot_be_saved',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es');
        await settings.whenTheAppOpens();
        settings.givenTheStorageFails();

        // Act
        await settings.whenThePlayerTapsTheChipOf(AppLanguage.en);

        // Assert
        settings
          ..thenTheTitleIs('Ajustes')
          ..thenTheSelectedLanguageIs(AppLanguage.es)
          ..thenTheSaveFailureIsShown(
            'No pudimos guardar el cambio. Prueba de nuevo.',
          );
      },
    );

    testWidgets('should_show_no_save_failure_when_only_reading_fails', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheStorageFails();

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheTitleIs('Ajustes')
        ..thenNoSaveFailureIsShown();
    });

    testWidgets('should_name_each_language_in_its_own_language', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenEachLanguageIsNamedInItsOwnLanguage();
    });
  });

  group('RN-COM-112', () {
    testWidgets('should_show_the_spanish_texts_of_the_screen_when_in_spanish', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheSectionsAre(
          sound: 'SONIDO',
          language: 'IDIOMA',
          account: 'CUENTA',
        )
        ..thenTheAccountInvitesToSignIn(
          'Juega sin cuenta o crea una para guardar tu progreso en la nube',
          'Iniciar sesión',
        )
        ..thenTheFooterSays('Versión 1.0');
    });
  });

  group('NAV-03', () {
    testWidgets('should_leave_out_what_no_rule_asks_for_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenOnlyWhatHasARuleIsShown([
        'Figura de las celdas',
        'FIGURA DE LAS CELDAS',
        'Hexágonos',
        'Reducir movimiento',
        'Volumen de la música',
      ]);
    });

    testWidgets('should_go_back_when_the_player_taps_back', (tester) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.whenTheAppOpens();

      // Act
      await settings.whenThePlayerTapsBack();

      // Assert
      settings.thenTheScreenWentBack(1);
    });

    testWidgets('should_disable_sign_in_when_nothing_opens_the_account', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenSignInIsEnabled(enabled: false);
    });

    testWidgets('should_fit_the_base_width_when_the_texts_are_longest', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenNothingOverflows();
    });
  });

  group('RN-COM-111', () {
    testWidgets('should_have_both_sounds_on_when_the_player_never_chose', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: true, musicOn: true);
    });

    testWidgets('should_keep_the_effects_on_when_the_music_is_tapped', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheMusic();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: true, musicOn: false);
    });

    testWidgets('should_keep_the_music_on_when_the_effects_are_tapped', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheSoundEffects();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: false, musicOn: true);
    });

    testWidgets('should_keep_the_audio_choices_when_the_app_opens_again', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenThePlayerTurnedTheMusicOff();

      // Act
      await settings.whenTheAppOpensAgain();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: true, musicOn: false);
    });

    testWidgets('should_show_the_saved_choices_when_the_app_opens', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenThePlayerTurnedOff(effects: true, music: true);

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: false, musicOn: false);
    });

    testWidgets('should_say_it_when_a_sound_choice_cannot_be_saved', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenTheAppIsOpen();
      settings.givenTheStorageFails();

      // Act
      await settings.whenThePlayerTapsTheMusic();

      // Assert
      settings
        ..thenTheSoundSwitchesAre(effectsOn: true, musicOn: true)
        ..thenTheSaveFailureIsShown(
          'No pudimos guardar el cambio. Prueba de nuevo.',
        )
        ..thenTheSaveFailureIsAnnounced()
        ..thenTheSaveFailureIsInTheSoundSection();
    });

    testWidgets('should_clear_the_failure_when_a_later_tap_is_saved', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenAFailedMusicChange();

      // Act
      await settings.whenThePlayerTapsTheMusic();

      // Assert
      settings
        ..thenNoSaveFailureIsShown()
        ..thenTheSoundSwitchesAre(effectsOn: true, musicOn: false);
    });

    testWidgets('should_turn_the_music_on_again_when_it_is_tapped_off', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');
      await settings.givenThePlayerTurnedTheMusicOff();

      // Act
      await settings.whenThePlayerTapsTheMusic();

      // Assert
      settings.thenTheSoundSwitchesAre(effectsOn: true, musicOn: true);
    });
  });

  group('RF-71', () {
    testWidgets(
      'should_show_the_display_name_and_not_offer_to_sign_in_when_an_account_signed_in',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheAccountSignedIn('Ana');

        // Act
        await settings.whenTheAppOpens();

        // Assert
        settings.thenTheAccountSays('Sesión iniciada como Ana');
      },
    );

    testWidgets('should_say_it_in_english_when_the_device_speaks_english', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheAccountSignedIn('Ana');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheAccountSays('Signed in as Ana');
    });

    testWidgets('should_offer_to_sign_out_when_an_account_signed_in', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheAccountSignedIn('Ana');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheAccountOffersToSignOut('Cerrar sesión');
    });

    testWidgets(
      'should_offer_to_sign_out_in_english_when_the_device_speaks_english',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en')
          ..givenTheAccountSignedIn('Ana');

        // Act
        await settings.whenTheAppOpens();

        // Assert
        settings.thenTheAccountOffersToSignOut('Sign out');
      },
    );

    testWidgets('should_not_offer_to_sign_out_when_the_guest_plays', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenSigningOutIsNotOffered();
    });
  });

  group('NAV-06', () {
    testWidgets('should_offer_to_create_an_account_when_the_guest_plays', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheAccountOffersToCreateOne('Crear cuenta');
    });

    testWidgets(
      'should_offer_to_create_an_account_in_english_when_in_english',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en');

        // Act
        await settings.whenTheAppOpens();

        // Assert
        settings.thenTheAccountOffersToCreateOne('Create account');
      },
    );
  });

  group('RN-COM-89', () {
    testWidgets('should_invite_to_sign_in_again_when_the_player_signs_out', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheAccountSignedIn('Ana');
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerSignsOut();

      // Assert
      settings
        ..thenTheAccountInvitesToSignIn(
          'Juega sin cuenta o crea una para guardar tu progreso en la nube',
          'Iniciar sesión',
        )
        ..thenSigningOutIsNotOffered();
    });
  });

  group('SEC-MOB-04', () {
    testWidgets(
      'should_show_the_failure_when_the_session_cannot_be_forgotten',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheAccountSignedIn('Ana')
          ..givenTheSessionCannotBeForgotten();
        await settings.givenTheAppIsOpen();

        // Act
        await settings.whenThePlayerSignsOut();

        // Assert
        settings.thenTheSignOutFailureSays(
          'No pudimos guardar en tu dispositivo. Prueba de nuevo.',
        );
      },
    );

    testWidgets(
      'should_still_show_the_account_when_the_session_cannot_be_forgotten',
      (tester) async {
        // Arrange
        final settings = SettingsScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheAccountSignedIn('Ana')
          ..givenTheSessionCannotBeForgotten();
        await settings.givenTheAppIsOpen();

        // Act
        await settings.whenThePlayerSignsOut();

        // Assert
        settings
          ..thenTheAccountSays('Sesión iniciada como Ana')
          ..thenTheAccountOffersToSignOut('Cerrar sesión');
      },
    );
  });

  group('RN-TOP-30', () {
    testWidgets('should_hide_the_shapes_when_there_is_only_one', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenNoShapeSectionIsShown();
    });

    testWidgets('should_offer_the_shapes_when_there_are_two', (tester) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheShapes(['hex', 'square']);

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheShapeSectionOffers('FIGURA DE LAS CELDAS', [
          'Hexágonos',
          'Cuadrados',
        ])
        ..thenTheSelectedShapeIs('hex')
        ..thenTheShapesAreNotLocked();
    });

    testWidgets('should_name_the_shapes_in_english_when_in_english', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheShapes(['hex', 'square']);

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheShapeSectionOffers('CELL SHAPE', ['Hexagons', 'Squares']);
    });

    testWidgets('should_keep_the_chosen_shape_when_the_app_opens_again', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheShapes(['hex', 'square']);
      await settings.givenTheAppIsOpen();
      await settings.whenThePlayerTapsTheShape('square');

      // Act
      await settings.whenTheAppOpensAgain();

      // Assert
      settings.thenTheSelectedShapeIs('square');
    });
  });

  group('RN-TOP-31', () {
    testWidgets('should_lock_the_shapes_when_a_game_is_in_progress', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheShapes(['hex', 'square'])
        ..givenAGameInProgressOn('hex');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheShapesAreLocked(
        'Termina o cierra tu partida para cambiar la figura.',
      );
    });

    testWidgets('should_keep_the_shape_when_a_locked_chip_is_tapped', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheShapes(['hex', 'square'])
        ..givenAGameInProgressOn('hex');
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheShape('square');

      // Assert
      settings.thenTheSelectedShapeIs('hex');
    });
  });

  group('RN-TOP-30', () {
    testWidgets('should_name_the_triangles_when_they_are_offered', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheShapes(['hex', 'tri']);

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheShapeSectionOffers('FIGURA DE LAS CELDAS', [
        'Hexágonos',
        'Triángulos',
      ]);
    });
  });

  group('RN-TND-20', () {
    testWidgets('should_offer_the_default_and_the_bought_themes', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheGuestBoughtTheTheme();

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheThemesOfferedAre(['Crema', ShopMother.theme]);
    });

    testWidgets('should_offer_only_the_default_theme_when_none_was_bought', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheThemesOfferedAre(['Crema']);
    });

    testWidgets('should_paint_the_app_with_the_theme_when_it_is_chosen', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheGuestBoughtTheTheme();
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheTheme(ShopMother.theme);

      // Assert
      settings.thenTheAppPaintsWith(HexaColors.lavanda);
    });
  });

  group('RN-TND-21', () {
    testWidgets('should_offer_the_bought_avatars_and_none', (tester) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheGuestBoughtTheAvatar();

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheAvatarsOfferedAre(['Sin avatar', ShopMother.avatar])
        ..thenTheAvatarDrawnIs(null);
    });

    testWidgets('should_draw_the_avatar_when_it_is_chosen', (tester) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheGuestBoughtTheAvatar();
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheAvatar(ShopMother.avatar);

      // Assert
      settings.thenTheAvatarDrawnIs('abi-taza');
    });
  });

  group('RN-COM-117', () {
    testWidgets('should_offer_the_symbols_shown_when_nothing_was_chosen', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings
        ..thenTheSymbolsChoiceIs(
          on: true,
          heading: 'ACCESIBILIDAD',
          label: 'Símbolos en las fichas',
          show: 'Mostrar',
          hide: 'Ocultar',
        )
        ..thenTheTilesShowSymbols(on: true);
    });

    testWidgets('should_stop_drawing_symbols_when_the_player_hides_them', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');
      await settings.givenTheAppIsOpen();

      // Act
      await settings.whenThePlayerTapsTheSymbols(on: false);

      // Assert
      settings
        ..thenTheSymbolsChoiceIs(
          on: false,
          heading: 'ACCESSIBILITY',
          label: 'Symbols on tiles',
          show: 'Show',
          hide: 'Hide',
        )
        ..thenTheTilesShowSymbols(on: false);
    });

    testWidgets('should_keep_the_symbols_hidden_when_the_app_opens_again', (
      tester,
    ) async {
      // Arrange
      final settings = SettingsScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');
      await settings.givenTheAppIsOpen();
      await settings.whenThePlayerTapsTheSymbols(on: false);

      // Act
      await settings.whenTheAppOpensAgain();

      // Assert
      settings.thenTheTilesShowSymbols(on: false);
    });
  });
}
