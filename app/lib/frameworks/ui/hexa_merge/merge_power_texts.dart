import 'package:hexa_variants/hexa_variants.dart';

import '../game/power_texts.dart';

/// The texts of the three powers of Hexa Merge, by their catalog `id`
/// (RN-HM-90 to 93, RN-POD-42).
final Map<String, PowerTexts> mergePowerTexts = Map.unmodifiable({
  MergePowers.hammer.id: PowerTexts(
    name: (texts) => texts.mergePowerHammer,
    instruction: (texts) => texts.mergePowerHammerInstruction,
  ),
  MergePowers.swap.id: PowerTexts(
    name: (texts) => texts.mergePowerSwap,
    instruction: (texts) => texts.mergePowerSwapInstruction,
  ),
  MergePowers.broom.id: PowerTexts(
    name: (texts) => texts.mergePowerBroom,
    instruction: (texts) => texts.mergePowerBroomInstruction,
  ),
});
