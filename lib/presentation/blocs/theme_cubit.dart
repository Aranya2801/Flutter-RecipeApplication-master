import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/datasources/user_store.dart';

/// Light / dark / follow system. Read synchronously from storage at start so
/// there's no flash of the wrong theme (the old bloc loaded it async after
/// the first frame).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._store) : super(_store.themeMode);

  final UserStore _store;

  Future<void> setMode(ThemeMode mode) async {
    emit(mode);
    await _store.setThemeMode(mode);
  }
}
