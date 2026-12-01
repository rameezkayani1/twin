import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:twin/views/Authrization/login_page.dart';
import 'package:twin/views/shell_view.dart';

// ── Design tokens ───────────────────────────────────────────────────────────
const _orange = Color(0xFFFF7A00);
const _navy = Color(0xFF1B1464);
const _peach = Color(0xFFFFE3C7);
const _cream = Color(0xFFFFF7EE);

/// Brand logo (register in pubspec.yaml under flutter > assets).
const _logoAsset = 'assets/logo.jpeg';

/// Optional cut-out PNG (transparent background). Empty = built-in illustration.
const _heroUrl = '';

enum _Provider { google, apple }

class SplashLogin extends StatefulWidget {
  const SplashLogin({super.key});

  @override
  State<SplashLogin> createState() => _SplashLoginState();
}

class _SplashLoginState extends State<SplashLogin> {
  _Provider? _busyWith;
  bool get _busy => _busyWith != null;

  /// Email and Sign Up open the LoginView page.
  void _openLogin() => Get.to(() => LoginView());

  // ── Google (google_sign_in v7 + Firebase Auth) ────────────────────────────
  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() => _busyWith = _Provider.google);
    try {
      // GoogleSignIn.instance.initialize() is called once in main.dart.
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      final cred = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(cred);
      Get.offAll(() => const ShellView());
    } on GoogleSignInException catch (e) {
      // User closed the sheet → stay silent.
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showError('Google sign-in failed', e.toString());
      }
    } catch (e) {
      _showError('Google sign-in failed', e.toString());
    } finally {
      if (mounted) setState(() => _busyWith = null);
    }
  }

  // ── Apple (Firebase Auth native provider flow) ────────────────────────────
  Future<void> _signInWithApple() async {
    if (_busy) return;
    setState(() => _busyWith = _Provider.apple);
    try {
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');

      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
      Get.offAll(() => const ShellView());
    } on FirebaseAuthException catch (e) {
      // Cancelled by the user → stay silent.
      const cancelled = {
        'canceled',
        'cancelled',
        'popup-closed-by-user',
        'web-context-canceled',
        'user-cancelled',
      };
      if (!cancelled.contains(e.code)) {
        _showError('Apple sign-in failed', e.message ?? e.code);
      }
    } catch (e) {
      _showError('Apple sign-in failed', e.toString());
    } finally {
      if (mounted) setState(() => _busyWith = null);
    }
  }

  void _showError(String title, String msg) => Get.snackbar(
    title,
    msg,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(12),
    maxWidth: 520,
  );

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _peach,
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_cream, _peach],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) =>
              box.maxWidth >= 720 ? _wide(box) : _narrow(box),
        ),
      ),
    ),
  );

  /// Phones & small tablets: hero on top, orange sheet at the bottom.
  Widget _narrow(BoxConstraints box) => Column(
    children: [
      Expanded(child: _hero()),
      Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: box.maxHeight * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: _panel(compact: box.maxWidth < 360),
          ),
        ),
      ),
    ],
  );

  /// Tablets / desktop / web: framed card, hero left, panel right.
  Widget _wide(BoxConstraints box) {
    final h = (box.maxHeight - 48).clamp(480.0, 760.0);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: box.maxWidth.clamp(0.0, 1040.0) - 48,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33FF7A00),
                blurRadius: 40,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(child: _hero()),
              SizedBox(
                width: 440,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Align(alignment: Alignment.center, child: _panel()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Hero (image + brand) ──────────────────────────────────────────────────
  Widget _hero() => Stack(
    children: [
      const Positioned.fill(child: CustomPaint(painter: _DotsPainter())),
      Positioned.fill(
        top: 64,
        child: _heroUrl.isEmpty
            ? const _FallbackHero()
            : Image.network(
                _heroUrl,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                loadingBuilder: (c, child, p) =>
                    p == null ? child : const _FallbackHero(),
                errorBuilder: (c, e, s) => const _FallbackHero(),
              ),
      ),
      Positioned(
        left: 20,
        right: 20,
        top: 16,
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Image.asset(
                _logoAsset,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) =>
                    const Icon(Icons.handyman, color: Colors.white, size: 24),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Twins Handyman llc',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  // ── Orange bottom panel ───────────────────────────────────────────────────
  Widget _panel({bool compact = false}) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: _orange,
      borderRadius: BorderRadius.circular(40),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40FF7A00),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 22 : 28,
        compact ? 16 : 24,
        20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 68 : 84,
            height: compact ? 68 : 84,
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                _logoAsset,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) =>
                    const Icon(Icons.handyman, color: _orange, size: 36),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome to Twins Handyman',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 20 : 24,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'NEW JERSEY.',
            style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
          ),
          const SizedBox(height: 22),

          // Primary: email
          _pill(
            label: 'Sign in with Email',
            icon: const Icon(Icons.mail_outline, size: 22),
            bg: _navy,
            fg: Colors.white,
            onTap: _openLogin,
          ),

          const SizedBox(height: 18),
          _divider(),
          const SizedBox(height: 18),

          // Google + Apple in ONE row
          Row(
            children: [
              Expanded(child: _socialButton(_Provider.google, compact)),
              const SizedBox(width: 12),
              Expanded(child: _socialButton(_Provider.apple, compact)),
            ],
          ),

          const SizedBox(height: 14),
          GestureDetector(
            onTap: _busy ? null : _openLogin,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text.rich(
                textAlign: TextAlign.center,
                TextSpan(
                  style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
                  children: [
                    TextSpan(text: "Don't have an account? "),
                    TextSpan(
                      text: 'SIGN UP',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _divider() => const Row(
    children: [
      Expanded(child: Divider(color: Color(0x80FFFFFF), thickness: 1)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'or continue with',
          style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 12.5),
        ),
      ),
      Expanded(child: Divider(color: Color(0x80FFFFFF), thickness: 1)),
    ],
  );

  /// Compact social button used side-by-side in a row.
  Widget _socialButton(_Provider p, bool compact) {
    final isGoogle = p == _Provider.google;
    final loading = _busyWith == p;

    final Widget icon = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: isGoogle ? _orange : Colors.white,
            ),
          )
        : isGoogle
        ? const _GoogleG()
        : const Icon(Icons.apple, size: 26);

    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: _busy
            ? null
            : (isGoogle ? _signInWithGoogle : _signInWithApple),
        style: ElevatedButton.styleFrom(
          backgroundColor: isGoogle ? Colors.white : Colors.black,
          foregroundColor: isGoogle ? Colors.black87 : Colors.white,
          disabledBackgroundColor: isGoogle ? Colors.white70 : Colors.black87,
          disabledForegroundColor: isGoogle ? Colors.black45 : Colors.white70,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
          shape: const StadiumBorder(),
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: compact ? 14 : 16,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            SizedBox(width: compact ? 6 : 10),
            Flexible(
              child: Text(
                isGoogle ? 'Google' : 'Apple',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Full-width pill button (email).
  Widget _pill({
    required String label,
    required Widget icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) => SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton(
      onPressed: _busy ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 12),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    ),
  );
}

// ── Google "G" mark (no extra asset needed) ─────────────────────────────────
class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (r) => const LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        Color(0xFFEA4335),
        Color(0xFFFBBC05),
        Color(0xFF34A853),
        Color(0xFF4285F4),
      ],
    ).createShader(r),
    child: const Text(
      'G',
      style: TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.w900,
        height: 1,
      ),
    ),
  );
}

// ── Decorative dot grid ─────────────────────────────────────────────────────
class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x40FF7A00);
    const gap = 9.0;
    final left = size.width * 0.12;
    final top = size.height * 0.28;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        canvas.drawCircle(Offset(left + c * gap, top + r * gap), 1.2, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── Illustration shown while the photo loads or if no hero image is set ─────
class _FallbackHero extends StatelessWidget {
  const _FallbackHero();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final s = (box.biggest.shortestSide * 0.8).clamp(100.0, 420.0);
      Widget chip(IconData i, Alignment a, Color bg) => Align(
        alignment: a,
        child: Container(
          width: s * 0.2,
          height: s * 0.2,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(i, color: Colors.white, size: s * 0.1),
        ),
      );
      return Center(
        child: SizedBox(
          width: s,
          height: s,
          child: Stack(
            children: [
              Center(
                child: Container(
                  width: s * 0.78,
                  height: s * 0.78,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(s * 0.12),
                    child: Image.asset(
                      _logoAsset,
                      fit: BoxFit.contain,
                      errorBuilder: (c, e, st) => Icon(
                        Icons.engineering,
                        size: s * 0.46,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              chip(Icons.hardware, Alignment.topLeft, _navy),
              chip(Icons.plumbing, Alignment.topRight, _orange),
              chip(Icons.format_paint, Alignment.bottomLeft, _orange),
              chip(Icons.electrical_services, Alignment.bottomRight, _navy),
            ],
          ),
        ),
      );
    },
  );
}
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:google_sign_in/google_sign_in.dart';
// import 'package:twin/views/Authrization/login_page.dart';
// import 'package:twin/views/shell_view.dart';
// // TODO: adjust this path to wherever ShellView lives in your project.

// // ── Design tokens ───────────────────────────────────────────────────────────
// const _orange = Color(0xFFFF7A00);
// const _navy = Color(0xFF1B1464);
// const _peach = Color(0xFFFFE3C7);
// const _cream = Color(0xFFFFF7EE);

// /// Brand logo (register in pubspec.yaml under flutter > assets).
// const _logoAsset = 'assets/logo.jpeg';

// /// Replace with your own cut-out PNG (transparent background) for best result.
// /// Leave empty to show the built-in illustration instead.
// const _heroUrl = '';

// class SplashLogin extends StatefulWidget {
//   const SplashLogin({super.key});

//   @override
//   State<SplashLogin> createState() => _SplashLoginState();
// }

// class _SplashLoginState extends State<SplashLogin> {
//   bool _busy = false;

//   /// Email and Sign Up open the LoginView page.
//   void _openLogin() => Get.to(() => LoginView());

//   /// Google button signs in directly (google_sign_in v7 + Firebase Auth).
//   Future<void> _signInWithGoogle() async {
//     if (_busy) return;
//     setState(() => _busy = true);
//     try {
//       // GoogleSignIn.instance.initialize() is called once in main.dart.
//       final account = await GoogleSignIn.instance.authenticate();
//       final idToken = account.authentication.idToken;
//       final cred = GoogleAuthProvider.credential(idToken: idToken);
//       await FirebaseAuth.instance.signInWithCredential(cred);

//       // Success → open the main shell and clear the back stack.
//       Get.offAll(() => const ShellView());
//     } catch (e) {
//       Get.snackbar(
//         'Google sign-in failed',
//         e.toString(),
//         snackPosition: SnackPosition.BOTTOM,
//       );
//     } finally {
//       if (mounted) setState(() => _busy = false);
//     }
//   }

//   // ── Build ─────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) => Scaffold(
//     backgroundColor: _peach,
//     body: Container(
//       decoration: const BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [_cream, _peach],
//         ),
//       ),
//       child: SafeArea(
//         child: LayoutBuilder(
//           builder: (context, box) =>
//               box.maxWidth >= 720 ? _wide(box) : _narrow(box),
//         ),
//       ),
//     ),
//   );

//   /// Phones & small tablets: hero on top, orange sheet at the bottom.
//   Widget _narrow(BoxConstraints box) => Column(
//     children: [
//       Expanded(child: _hero()),
//       Align(
//         alignment: Alignment.bottomCenter,
//         child: ConstrainedBox(
//           constraints: BoxConstraints(
//             maxWidth: 520,
//             maxHeight: box.maxHeight * 0.85,
//           ),
//           child: Padding(
//             padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
//             child: _panel(),
//           ),
//         ),
//       ),
//     ],
//   );

//   /// Tablets / desktop / web: framed card, hero left, panel right.
//   Widget _wide(BoxConstraints box) {
//     final h = (box.maxHeight - 48).clamp(420.0, 700.0);
//     return Center(
//       child: SingleChildScrollView(
//         padding: const EdgeInsets.all(24),
//         child: Container(
//           width: box.maxWidth.clamp(0.0, 1040.0) - 48,
//           height: h,
//           clipBehavior: Clip.antiAlias,
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(40),
//             boxShadow: const [
//               BoxShadow(
//                 color: Color(0x33FF7A00),
//                 blurRadius: 40,
//                 offset: Offset(0, 20),
//               ),
//             ],
//           ),
//           child: Row(
//             children: [
//               Expanded(child: _hero()),
//               SizedBox(
//                 width: 440,
//                 child: Padding(
//                   padding: const EdgeInsets.all(16),
//                   child: Align(alignment: Alignment.center, child: _panel()),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ── Hero (image + brand) ──────────────────────────────────────────────────
//   Widget _hero() => Stack(
//     children: [
//       const Positioned.fill(child: CustomPaint(painter: _DotsPainter())),
//       Positioned.fill(
//         top: 64,
//         child: _heroUrl.isEmpty
//             ? const _FallbackHero()
//             : Image.network(
//                 _heroUrl,
//                 fit: BoxFit.contain,
//                 alignment: Alignment.bottomCenter,
//                 loadingBuilder: (c, child, p) =>
//                     p == null ? child : const _FallbackHero(),
//                 errorBuilder: (c, e, s) => const _FallbackHero(),
//               ),
//       ),
//       Positioned(
//         left: 20,
//         top: 16,
//         child: Row(
//           children: [
//             Container(
//               width: 46,
//               height: 46,
//               padding: const EdgeInsets.all(6),
//               decoration: BoxDecoration(
//                 color: Colors.black,
//                 borderRadius: BorderRadius.circular(14),
//                 boxShadow: const [
//                   BoxShadow(
//                     color: Color(0x26000000),
//                     blurRadius: 10,
//                     offset: Offset(0, 4),
//                   ),
//                 ],
//               ),
//               child: Image.asset(
//                 _logoAsset,
//                 fit: BoxFit.contain,
//                 errorBuilder: (c, e, s) =>
//                     const Icon(Icons.handyman, color: Colors.black, size: 24),
//               ),
//             ),
//             const SizedBox(width: 10),
//             const Text(
//               'Twins Handyman llc',
//               style: TextStyle(
//                 color: _navy,
//                 fontWeight: FontWeight.w800,
//                 fontSize: 17,
//               ),
//             ),
//           ],
//         ),
//       ),
//     ],
//   );

//   // ── Orange bottom panel ───────────────────────────────────────────────────
//   Widget _panel() => Container(
//     width: double.infinity,
//     decoration: BoxDecoration(
//       color: _orange,
//       borderRadius: BorderRadius.circular(40),
//       boxShadow: const [
//         BoxShadow(
//           color: Color(0x40FF7A00),
//           blurRadius: 24,
//           offset: Offset(0, 10),
//         ),
//       ],
//     ),
//     child: SingleChildScrollView(
//       padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width: 84,
//             height: 84,
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: Colors.black,
//               shape: BoxShape.circle,
//               boxShadow: const [
//                 BoxShadow(
//                   color: Color(0x33000000),
//                   blurRadius: 14,
//                   offset: Offset(0, 6),
//                 ),
//               ],
//             ),
//             child: ClipOval(
//               child: Image.asset(
//                 _logoAsset,
//                 fit: BoxFit.contain,
//                 errorBuilder: (c, e, s) =>
//                     const Icon(Icons.handyman, color: _orange, size: 36),
//               ),
//             ),
//           ),
//           const SizedBox(height: 16),
//           const Text(
//             'Welcome to Twins Handyman',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               color: Colors.white,
//               fontWeight: FontWeight.w800,
//               fontSize: 24,
//             ),
//           ),
//           const SizedBox(height: 4),
//           const Text(
//             'NEW JERSEY.',
//             style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
//           ),
//           const SizedBox(height: 22),
//           _pill(
//             'Sign in with Email',
//             const Icon(Icons.mail_outline, size: 22),
//             _navy,
//             Colors.white,
//             _openLogin,
//           ),
//           const SizedBox(height: 12),
//           _pill(
//             _busy ? 'Signing in…' : 'Sign in with Google',
//             _busy
//                 ? const SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(strokeWidth: 2.5),
//                   )
//                 : const Icon(Icons.g_mobiledata, size: 34),
//             Colors.white,
//             Colors.black87,
//             _signInWithGoogle,
//           ),
//           const SizedBox(height: 14),
//           GestureDetector(
//             onTap: _openLogin,
//             behavior: HitTestBehavior.opaque,
//             child: const Padding(
//               padding: EdgeInsets.symmetric(vertical: 8),
//               child: Text.rich(
//                 TextSpan(
//                   style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
//                   children: [
//                     TextSpan(text: "Don't have an account? "),
//                     TextSpan(
//                       text: 'SIGN UP',
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     ),
//   );

//   Widget _pill(String t, Widget icon, Color bg, Color fg, VoidCallback onTap) =>
//       SizedBox(
//         width: double.infinity,
//         height: 54,
//         child: ElevatedButton(
//           onPressed: _busy ? null : onTap,
//           style: ElevatedButton.styleFrom(
//             backgroundColor: bg,
//             foregroundColor: fg,
//             elevation: 0,
//             shape: const StadiumBorder(),
//             textStyle: const TextStyle(
//               fontWeight: FontWeight.w600,
//               fontSize: 16,
//             ),
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               icon,
//               const SizedBox(width: 12),
//               Flexible(child: Text(t, overflow: TextOverflow.ellipsis)),
//             ],
//           ),
//         ),
//       );
// }

// // ── Decorative dot grid ─────────────────────────────────────────────────────
// class _DotsPainter extends CustomPainter {
//   const _DotsPainter();
//   @override
//   void paint(Canvas canvas, Size size) {
//     final p = Paint()..color = const Color(0x40FF7A00);
//     const gap = 9.0;
//     final left = size.width * 0.12;
//     final top = size.height * 0.28;
//     for (var r = 0; r < 9; r++) {
//       for (var c = 0; c < 9; c++) {
//         canvas.drawCircle(Offset(left + c * gap, top + r * gap), 1.2, p);
//       }
//     }
//   }

//   @override
//   bool shouldRepaint(covariant CustomPainter old) => false;
// }

// // ── Illustration shown while the photo loads or if no hero image is set ─────
// class _FallbackHero extends StatelessWidget {
//   const _FallbackHero();

//   @override
//   Widget build(BuildContext context) => LayoutBuilder(
//     builder: (context, box) {
//       final s = (box.biggest.shortestSide * 0.8).clamp(120.0, 420.0);
//       Widget chip(IconData i, Alignment a, Color bg) => Align(
//         alignment: a,
//         child: Container(
//           width: s * 0.2,
//           height: s * 0.2,
//           decoration: BoxDecoration(
//             color: bg,
//             shape: BoxShape.circle,
//             boxShadow: const [
//               BoxShadow(
//                 color: Color(0x22000000),
//                 blurRadius: 10,
//                 offset: Offset(0, 4),
//               ),
//             ],
//           ),
//           child: Icon(i, color: Colors.white, size: s * 0.1),
//         ),
//       );
//       return Center(
//         child: SizedBox(
//           width: s,
//           height: s,
//           child: Stack(
//             children: [
//               Center(
//                 child: Container(
//                   width: s * 0.78,
//                   height: s * 0.78,
//                   decoration: const BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: Colors.black,
//                   ),
//                   child: Padding(
//                     padding: EdgeInsets.all(s * 0.12),
//                     child: Image.asset(
//                       _logoAsset,
//                       fit: BoxFit.contain,
//                       errorBuilder: (c, e, st) => Icon(
//                         Icons.engineering,
//                         size: s * 0.46,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//               chip(Icons.hardware, Alignment.topLeft, _navy),
//               chip(Icons.plumbing, Alignment.topRight, _orange),
//               chip(Icons.format_paint, Alignment.bottomLeft, _orange),
//               chip(Icons.electrical_services, Alignment.bottomRight, _navy),
//             ],
//           ),
//         ),
//       );
//     },
//   );
// }
