import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../../../core/external_browser.dart';
import '../../../screens/home_screen.dart';
import '../../../services/api_service.dart';
import '../../../widgets/energy_orb_placeholder.dart';
import '../../../widgets/glass.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with WidgetsBindingObserver {
  bool waiting = false;
  bool entering = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ExternalBrowser.setAuthCallback(_callback);
    _restore();
  }

  Future<void> _restore() async {
    try {
      final uri = await ExternalBrowser.getInitialAuthUri();
      if (!mounted || entering) return;
      if (uri != null) {
        _callback(uri);
      } else if (ApiService.sessionId?.isNotEmpty == true) {
        _enter();
      }
    } catch (_) {
      _error('Could not restore sign-in. Please try again.');
    }
  }

  void _enter() {
    if (entering || !mounted) return;
    setState(() => entering = true);
    Navigator.of(
      context,
    ).pushReplacement(glassRoute(context, const HomeScreen()));
  }

  void _callback(String value) {
    if (!mounted || entering) return;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'rippo' || uri.host != 'auth') return;
    final id = uri.queryParameters['sessionId'];
    if (id == null || id.isEmpty) {
      _error('GitHub sign-in was unsuccessful. Please try again.');
      return;
    }
    ApiService.sessionId = id;
    _enter();
  }

  void _error(String message) {
    if (!mounted || entering) return;
    setState(() => waiting = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && waiting && !entering) {
      setState(() => waiting = false);
    }
  }

  Future<void> _login() async {
    if (waiting || entering) return;
    setState(() => waiting = true);
    try {
      await ExternalBrowser.launch(ExternalBrowser.oauthLoginUrl);
    } catch (_) {
      _error('Could not open GitHub sign-in. Please try again.');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ExternalBrowser.setAuthCallback(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Atmosphere(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, area) {
            final size = math.min(
              300.0,
              math.min(area.maxWidth * .68, area.maxHeight * .38),
            );
            return AnimatedOpacity(
              opacity: entering ? 0 : 1,
              duration: RippoTheme.timing(context, RippoTheme.shift),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: RippoTheme.gutter,
                      vertical: 20,
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: math.max(0, area.maxHeight - 112),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  EnergyOrbPlaceholder(
                                    size: size,
                                    state: OrbState.idle,
                                  ),
                                  SizedBox(
                                    height: math.min(36, area.maxHeight * .04),
                                  ),
                                  const Text(
                                    'Rippo',
                                    style: RippoTheme.caption,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Getting started',
                                    style: RippoTheme.title,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: GlassButton(
                            onPressed: waiting || entering ? null : _login,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                waiting
                                    ? 'Opening GitHub…'
                                    : 'Continue with GitHub',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
