import 'package:flutter/material.dart';
import 'package:guess_party/core/services/android_app_icon_service.dart';
import 'package:guess_party/core/services/app_icon_service.dart';

void main() => runApp(const MaterialApp(home: _IconTrial()));

class _IconTrial extends StatefulWidget {
  const _IconTrial();

  @override
  State<_IconTrial> createState() => _IconTrialState();
}

class _IconTrialState extends State<_IconTrial> {
  final _service = const AndroidAppIconService();
  LauncherIcon? _current;
  String? _lastError;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _update(_service.current);
  }

  Future<void> _update(Future<LauncherIcon> Function() operation) async {
    try {
      final current = await operation();
      if (!mounted) return;
      setState(() {
        _current = current;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _lastError = error.toString();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('current: ${_current?.name ?? '—'}'),
            for (final icon in LauncherIcon.values)
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() => _busy = true);
                        _update(() => _service.apply(icon));
                      },
                child: Text(icon.name),
              ),
            if (_lastError != null) Text(_lastError!),
          ],
        ),
      ),
    ),
  );
}
