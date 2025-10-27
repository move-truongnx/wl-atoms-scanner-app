import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ScannerService {
  final _scanStreamController = StreamController<String>.broadcast();
  Stream<String> get scanStream => _scanStreamController.stream;

  final _statusStreamController = StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusStreamController.stream;

  final StringBuffer _buffer = StringBuffer();
  Timer? _scanTimeout;
  bool _isInitialized = false;

  static const Duration _scanWindow = Duration(milliseconds: 100);
  bool Function(KeyEvent)? _keyEventHandler;

  Future<bool> initialize() async {
    try {
      _isInitialized = true;

      _keyEventHandler = (KeyEvent event) {
        final result = handleKeyEvent(event);
        return result == KeyEventResult.handled;
      };

      HardwareKeyboard.instance.addHandler(_keyEventHandler!);

      _statusStreamController.add('Scanner initialized');
      _statusStreamController.add('Ready to scan');
      return true;
    } catch (e) {
      _statusStreamController.add('Scanner error: $e');
      return false;
    }
  }

  KeyEventResult handleKeyEvent(KeyEvent event) {
    if (!_isInitialized) return KeyEventResult.ignored;

    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final character = event.character;

    if (character != null && character.isNotEmpty) {
      if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        _completeScan();
        return KeyEventResult.handled;
      }

      _scanTimeout?.cancel();
      _buffer.write(character);
      _scanTimeout = Timer(_scanWindow, _completeScan);

      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _completeScan() async {
    _scanTimeout?.cancel();

    String barcode = _buffer.toString().trim();
    _buffer.clear();

    if (barcode.isNotEmpty) {
      _scanStreamController.add(barcode);
      _statusStreamController.add('Scanned: $barcode');
    }
  }

  Future<void> dispose() async {
    _scanTimeout?.cancel();
    _buffer.clear();

    if (_keyEventHandler != null) {
      HardwareKeyboard.instance.removeHandler(_keyEventHandler!);
      _keyEventHandler = null;
    }

    _isInitialized = false;
    _scanStreamController.close();
    _statusStreamController.close();
  }
}
