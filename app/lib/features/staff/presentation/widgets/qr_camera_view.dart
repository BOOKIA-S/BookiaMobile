import 'dart:async';

import 'package:bookia_mobile/features/scanner/presentation/widgets/camera_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Builds the live camera of the pickup scanner. Tests override it with a
/// fake that emits codes, because the camera plugin does not run in
/// `flutter test`.
final qrCameraViewProvider = Provider<Widget Function(OnCode onCode)>(
  (ref) =>
      (onCode) => QrCameraView(onCode: onCode),
);

/// Back camera that reads the QR code of a reservation.
class QrCameraView extends StatefulWidget {
  const QrCameraView({required this.onCode, super.key});

  final OnCode onCode;

  @override
  State<QrCameraView> createState() => _QrCameraViewState();
}

class _QrCameraViewState extends State<QrCameraView> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      MobileScanner(
        controller: _controller,
        onDetect: (capture) {
          final code = capture.barcodes.firstOrNull?.rawValue;
          if (code != null) widget.onCode(code);
        },
        errorBuilder: (_, error) => _CameraError(error: error),
      ),
      Align(
        alignment: Alignment.topRight,
        child: IconButton.filledTonal(
          icon: const Icon(Icons.flashlight_on_outlined),
          tooltip: 'Linterna',
          onPressed: () => unawaited(_controller.toggleTorch()),
        ),
      ),
    ],
  );
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          error.errorCode == MobileScannerErrorCode.permissionDenied
              ? 'Necesitamos la cámara para leer el QR. '
                    'Actívala en los ajustes del teléfono.'
              : 'No pudimos abrir la cámara.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    ),
  );
}
