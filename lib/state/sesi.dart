import 'package:flutter/foundation.dart';

// Status sesi sementara (dummy). Nanti diganti data dari API.
class Sesi {
  static final ValueNotifier<bool> sudahLogin = ValueNotifier(false);
  static final ValueNotifier<bool> profilLengkap = ValueNotifier(false);
}