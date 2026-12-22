import 'package:equatable/equatable.dart';

/// What the player can change in the menu.
class SettingsState extends Equatable {
  const new({required this.shadows});

  /// Whether the sun casts shadows.
  final bool shadows;

  @override
  List<Object> get props => [shadows];
}
