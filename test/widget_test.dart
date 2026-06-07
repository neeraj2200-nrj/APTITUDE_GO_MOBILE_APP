import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/main.dart';

// A mock HTTP overrides that intercepts network image calls
class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return MockHttpClient();
  }
}

class MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getUrl ||
        invocation.memberName == #openUrl ||
        invocation.memberName == #open ||
        invocation.memberName == #get) {
      return Future.value(MockHttpClientRequest());
    }
    return null;
  }
}

class MockHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = MockHttpHeaders();

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #close) {
      return Future.value(MockHttpClientResponse());
    }
    return null;
  }
}

class MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockHttpClientResponse implements HttpClientResponse {
  static const List<int> _transparentImage = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82
  ];

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _transparentImage.length;

  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentImage]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #headers) {
      return MockHttpHeaders();
    }
    return null;
  }
}

void main() {
  setUpAll(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = MockHttpOverrides();
    GoogleFonts.config.allowRuntimeFetching = false;

    // Mock path_provider MethodChannel to return a temp directory
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        return Directory.systemTemp.path;
      },
    );

    // Return mock assets mapping when GoogleFonts or AssetImage checks manifest
    binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (ByteData? message) async {
        if (message == null) return null;
        final key = utf8.decode(message.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes));
        
        final fontKeys = [
          'packages/google_fonts/fonts/PlusJakartaSans-Regular.ttf',
          'packages/google_fonts/fonts/PlusJakartaSans-Medium.ttf',
          'packages/google_fonts/fonts/PlusJakartaSans-Bold.ttf',
          'packages/google_fonts/fonts/PlusJakartaSans-SemiBold.ttf',
          'packages/google_fonts/fonts/PlusJakartaSans-ExtraBold.ttf',
          'packages/google_fonts/fonts/PlusJakartaSans-Light.ttf',
        ];
        
        if (key == 'AssetManifest.json') {
          final manifest = {
            for (final fk in fontKeys) fk: [fk],
            'assets/images/aptix_logo.png': ['assets/images/aptix_logo.png'],
          };
          return ByteData.view(Uint8List.fromList(utf8.encode(json.encode(manifest))).buffer);
        }
        if (key == 'AssetManifest.bin') {
          final manifest = {
            for (final fk in fontKeys) fk: [{'asset': fk}],
            'assets/images/aptix_logo.png': [{'asset': 'assets/images/aptix_logo.png'}],
          };
          return const StandardMessageCodec().encodeMessage(manifest);
        }
        
        if (key == 'assets/images/aptix_logo.png') {
          return ByteData.view(Uint8List.fromList(MockHttpClientResponse._transparentImage).buffer);
        }
        
        if (key.contains('PlusJakartaSans')) {
          final file = File('build/unit_test_assets/packages/cupertino_icons/assets/CupertinoIcons.ttf');
          if (file.existsSync()) {
            final bytes = file.readAsBytesSync();
            return ByteData.view(bytes.buffer);
          }
        }
        
        return null;
      },
    );
  });

  testWidgets('Aptitude GO App Auth Gate smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AptitudeGoApp());

    // Settle the splash screen timer (100ms) and fade transition
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify that the app starts at the Auth Gate and displays the Login Screen
    // because the user is initially not authenticated.
    expect(find.text('Aptitude GO!'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Username or Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
