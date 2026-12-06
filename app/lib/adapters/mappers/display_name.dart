/// The `displayName` of `common.schema.json` (RN-COM-109): 3 to 20
/// letters (with accented Latin letters), digits, space, `_`, `-` and `.`,
/// without a space at either end.
final _displayName = RegExp(
  r'^[A-Za-z0-9À-ÖØ-öø-ÿ_.-][A-Za-z0-9À-ÖØ-öø-ÿ_. -]{1,18}[A-Za-z0-9À-ÖØ-öø-ÿ_.-]$',
);

/// Whether [name] is a public name as the contract writes it; the mappers
/// refuse any other one (SEC-MOB-06).
bool isDisplayName(String name) => _displayName.hasMatch(name);
