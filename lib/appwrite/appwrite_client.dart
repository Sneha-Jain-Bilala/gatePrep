import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/appwrite_config.dart';

/// Holds initialized Appwrite SDK services (PRD Section 6.2 & 11).
class AppwriteServices {
  AppwriteServices({
    required this.client,
    required this.account,
    required this.tablesDB,
    required this.storage,
    required this.functions,
    required this.realtime,
  });

  factory AppwriteServices.create() {
    final client = Client();
    if (AppwriteConfig.endpoint.trim().isNotEmpty) {
      client.setEndpoint(AppwriteConfig.endpoint);
    }
    if (AppwriteConfig.projectId.trim().isNotEmpty) {
      client.setProject(AppwriteConfig.projectId);
    }
    if (AppwriteConfig.selfSigned) {
      client.setSelfSigned(status: true);
    }

    return AppwriteServices(
      client: client,
      account: Account(client),
      tablesDB: TablesDB(client),
      storage: Storage(client),
      functions: Functions(client),
      realtime: Realtime(client),
    );
  }

  final Client client;
  final Account account;
  final TablesDB tablesDB;
  final Storage storage;
  final Functions functions;
  final Realtime realtime;
}

final appwriteServicesProvider = Provider<AppwriteServices>((ref) {
  return AppwriteServices.create();
});
