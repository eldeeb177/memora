import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/persistence_service.dart'; // قم بتعديل المسار حسب مشروعك

class AudioSettingsState {
  final bool isSoundEnabled;
  final bool isMusicEnabled;

  const AudioSettingsState({
    required this.isSoundEnabled,
    required this.isMusicEnabled,
  });

  AudioSettingsState copyWith({bool? isSoundEnabled, bool? isMusicEnabled}) {
    return AudioSettingsState(
      isSoundEnabled: isSoundEnabled ?? this.isSoundEnabled,
      isMusicEnabled: isMusicEnabled ?? this.isMusicEnabled,
    );
  }
}

class AudioSettingsNotifier extends Notifier<AudioSettingsState> {
  @override
  AudioSettingsState build() {
    final persistence = ref.read(persistenceServiceProvider);
    return AudioSettingsState(
      isSoundEnabled: persistence.isSoundEnabled,
      isMusicEnabled: persistence.isMusicEnabled,
    );
  }

  void toggleSound(bool enabled) {
    ref.read(persistenceServiceProvider).setSoundEnabled(enabled);
    state = state.copyWith(isSoundEnabled: enabled);
  }

  void toggleMusic(bool enabled) {
    ref.read(persistenceServiceProvider).setMusicEnabled(enabled);
    state = state.copyWith(isMusicEnabled: enabled);
  }
}

final audioSettingsProvider = NotifierProvider<AudioSettingsNotifier, AudioSettingsState>(
  AudioSettingsNotifier.new,
);