import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'app.dart';
import 'config/env.dart';
import 'state/token_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TruthFilesApp(
    api: ApiClient(baseUrl: Env.apiBaseUrl),
    storage: SecureTokenStorage(),
  ));
}
