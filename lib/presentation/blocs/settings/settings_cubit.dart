import 'package:flutter_bloc/flutter_bloc.dart';

/// Cubit que maneja el estado de la pantalla de Configuración.
class SettingsCubit extends Cubit<int> {
  SettingsCubit() : super(0);

  void selectTab(int index) => emit(index);
}