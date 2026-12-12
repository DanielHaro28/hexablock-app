import 'package:hexa_application/hexa_application.dart';

import '../cosmetic/cosmetic_cubit.dart';

/// The presenter of the theme (RN-TND-20): the whole app listens to it, so
/// a new theme shows at once.
final class ThemeCubit extends CosmeticCubit<SelectTheme> {
  /// A presenter over [getTheme] and [selectTheme].
  ThemeCubit({
    required ICommandService<(), CosmeticChoice> getTheme,
    required ICommandService<SelectTheme, CosmeticChoice> selectTheme,
  }) : super(getTheme, selectTheme, SelectTheme.new);
}
