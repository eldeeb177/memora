import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/persistence_service.dart';
import '../domain/item_theme_model.dart';

class SelectedThemeNotifier extends Notifier<ItemThemeModel> {
  @override
  ItemThemeModel build() {
    final themeId = ref.read(persistenceServiceProvider).selectedThemeId;
    return getThemeById(themeId);
  }

  void setTheme(ItemThemeModel theme) {
    ref.read(persistenceServiceProvider).setSelectedThemeId(theme.id);
    state = theme;
  }
}

final selectedThemeProvider =
    NotifierProvider<SelectedThemeNotifier, ItemThemeModel>(
  SelectedThemeNotifier.new,
);
