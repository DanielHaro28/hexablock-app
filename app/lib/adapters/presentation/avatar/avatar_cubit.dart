import 'package:hexa_application/hexa_application.dart';

import '../cosmetic/cosmetic_cubit.dart';

/// The presenter of the avatar (RN-TND-21): the settings and the shop listen
/// to it.
final class AvatarCubit extends CosmeticCubit<SelectAvatar> {
  /// A presenter over [getAvatar] and [selectAvatar].
  AvatarCubit({
    required ICommandService<(), CosmeticChoice> getAvatar,
    required ICommandService<SelectAvatar, CosmeticChoice> selectAvatar,
  }) : super(getAvatar, selectAvatar, SelectAvatar.new);
}
