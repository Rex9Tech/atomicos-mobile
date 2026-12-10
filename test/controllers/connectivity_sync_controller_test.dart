import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/controllers/connectivity_sync.controller.dart';
import 'package:atomicos_mobile/services/media_upload.service.dart';
import 'package:atomicos_mobile/services/network.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';

import '../mocks/test_services.dart';

class _TrackingSocketService extends FakeSocketService {
  int reconnectCalls = 0;

  @override
  void reconnectIfNeeded() {
    reconnectCalls++;
  }
}

class _TrackingMediaUploadService extends FakeMediaUploadService {
  int retryOnReconnectCalls = 0;

  @override
  Future<void> retryPendingOnReconnect() async {
    retryOnReconnectCalls++;
  }
}

void main() {
  late NetworkService network;
  late _TrackingSocketService socket;
  late _TrackingMediaUploadService uploads;

  setUp(() {
    Get.testMode = true;
    network = NetworkService(autoInit: false);
    socket = _TrackingSocketService();
    uploads = _TrackingMediaUploadService();

    Get.put<NetworkService>(network);
    Get.put<SocketService>(socket);
    Get.put<MediaUploadService>(uploads);
    Get.put<ConnectivitySyncController>(ConnectivitySyncController());
  });

  tearDown(() {
    network.reset();
    Get.reset();
  });

  group('ConnectivitySyncController', () {
    test('triggers reconnect and upload retry only on offline -> online transition', () {
      expect(socket.reconnectCalls, 0);
      expect(uploads.retryOnReconnectCalls, 0);

      // Going offline should not trigger reconnect sync.
      network.simulateOffline();
      expect(socket.reconnectCalls, 0);
      expect(uploads.retryOnReconnectCalls, 0);

      // Coming back online triggers both socket reconnect and pending uploads.
      network.simulateOnline();
      expect(socket.reconnectCalls, 1);
      expect(uploads.retryOnReconnectCalls, 1);

      // Duplicate online signal without an offline gap is a no-op.
      network.simulateOnline();
      expect(socket.reconnectCalls, 1);
      expect(uploads.retryOnReconnectCalls, 1);
    });
  });
}
