import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/mavora_supabase.dart';
import 'services/mavora_auth_service.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'home_screen.dart' as mavora_home;

// Compatibility wrapper for navigation sites that pass the shared-product ID.
// HomeScreen itself listens for MAVORA product deep links.
class HomeScreen extends StatelessWidget {
  final VoidCallback? onLogout;
  final String? initialProductId;

  const HomeScreen({
    super.key,
    this.onLogout,
    this.initialProductId,
  });

  @override
  Widget build(BuildContext context) {
    return mavora_home.HomeScreen(onLogout: onLogout);
  }
}

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

// Deep link produk MAVORA: mavora://produk/<id_produk>
String? _pendingSharedProductId;
// ignore: unused_element
StreamSubscription<Uri>? _appLinkSubscription;

String? _productIdFromAppLink(Uri uri) {
  if (uri.scheme != 'mavora' || uri.host != 'produk') return null;
  if (uri.pathSegments.isEmpty) return null;
  final id = uri.pathSegments.first.trim();
  return id.isEmpty ? null : id;
}

String? _takePendingSharedProductId() {
  final id = _pendingSharedProductId;
  _pendingSharedProductId = null;
  return id;
}

Future<void> _handleIncomingAppLink(Uri uri) async {
  final productId = _productIdFromAppLink(uri);
  if (productId == null) return;

  // Simpan dulu. Jika pengguna belum login, ID akan dipakai setelah login.
  _pendingSharedProductId = productId;

  if (!MavoraSupabase.initialized ||
      MavoraSupabase.client.auth.currentSession == null) {
    return;
  }

  try {
    final profile = await MavoraAuthService().getCurrentActiveStudent();
    if (profile == null) return;

    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    final destination = await _destinationForAuthenticatedUser(
      initialProductId: _takePendingSharedProductId(),
    );
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  } catch (error) {
    debugPrint('MAVORA product deep link failed: $error');
  }
}

bool _passwordRecoveryPending = false;
bool _passwordRecoveryNavigationStarted = false;
StreamSubscription<AuthState>? mavoraAuthSubscription;


void _handlePasswordRecoveryEvent(AuthState authState) {
  debugPrint(
    'MAVORA Auth Event: ${authState.event}',
  );

  if (authState.event != AuthChangeEvent.passwordRecovery) {
    return;
  }

  debugPrint('MAVORA: Password recovery callback diterima.');

  _passwordRecoveryPending = true;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_passwordRecoveryPending ||
        _passwordRecoveryNavigationStarted) {
      return;
    }

    final navigator = navigatorKey.currentState;

    if (navigator == null) {
      debugPrint(
        'MAVORA: Navigator belum siap, recovery menunggu SplashScreen.',
      );
      return;
    }

    _passwordRecoveryPending = false;
    _passwordRecoveryNavigationStarted = true;

    debugPrint(
      'MAVORA: Membuka halaman password baru.',
    );

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const ForgotPasswordPage(
          openedFromRecoveryLink: true,
        ),
      ),
      (route) => false,
    );
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await MavoraSupabase.initialize();

    // Pasang listener segera setelah Supabase.initialize selesai. SDK akan
    // memproses callback deep link dan mengirim passwordRecovery setelah init.
    if (MavoraSupabase.initialized) {
      mavoraAuthSubscription =
          MavoraSupabase.client.auth.onAuthStateChange.listen(
        _handlePasswordRecoveryEvent,
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('MAVORA auth event stream error: $error');
        },
      );
    }
  } catch (error) {
    // Aplikasi tetap menampilkan UI agar pengguna mendapat pesan yang jelas.
    // Aksi autentikasi akan dinonaktifkan sampai koneksi siap.
    debugPrint('MAVORA Supabase initialization failed: $error');
  }

  // Terima link saat aplikasi mati (initial link) maupun saat sudah terbuka.
  try {
    final appLinks = AppLinks();
    final initialUri = await appLinks.getInitialLink();
    if (initialUri != null) {
      _pendingSharedProductId = _productIdFromAppLink(initialUri);
    }
    _appLinkSubscription = appLinks.uriLinkStream.listen(
      _handleIncomingAppLink,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('MAVORA app link stream error: $error');
      },
    );
  } catch (error) {
    debugPrint('MAVORA app links initialization failed: $error');
  }

  runApp(const MavoraApp());
}

Future<void> signOutAndReturnToAuth() async {
  try {
    await MavoraAuthService().signOut();
  } catch (error) {
    debugPrint('MAVORA sign out failed: $error');
  }

  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const AuthPage()),
    (route) => false,
  );
}

Future<Widget> _destinationForAuthenticatedUser({
  String? initialProductId,
}) async {
  final authService = MavoraAuthService();
  final profile = await authService.getCurrentActiveStudent();
  if (profile == null) {
    throw const MavoraAuthException('Akun tidak aktif atau profil mahasiswa tidak ditemukan.');
  }

  final isSuperAdmin = await authService.isCurrentUserSuperAdmin();
  if (isSuperAdmin) {
    return AdminDashboardScreen(onLogout: signOutAndReturnToAuth);
  }

  return HomeScreen(
    onLogout: signOutAndReturnToAuth,
    initialProductId: initialProductId,
  );
}

String authErrorMessage(Object error) {
  if (error is MavoraAuthException) return error.message;

  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'NIM atau password tidak sesuai. Jika belum memiliki akun MAVORA, silakan daftar terlebih dahulu.';
    }
    if (message.contains('email not confirmed')) {
      return 'Email kampus belum diverifikasi. Periksa kotak masuk email.';
    }
    if (message.contains('user already registered')) {
      return 'NIM tersebut sudah terdaftar. Silakan masuk.';
    }
    if (message.contains('email_address_not_authorized')) {
      return 'Layanan email bawaan Supabase hanya mengirim ke email anggota organisasi project. Untuk email kampus lain, pengelola perlu menyiapkan SMTP khusus.';
    }
    if (message.contains('over_email_send_rate_limit') ||
        message.contains('email rate limit exceeded')) {
      return 'Batas pengiriman email Supabase tercapai. Coba lagi nanti.';
    }
    return error.message;
  }

  if (error is PostgrestException) {
    return 'Gagal membaca data akun. Periksa policy database dan koneksi.';
  }

  return 'Terjadi kesalahan. Periksa koneksi internet lalu coba kembali.';
}

// ==========================================
// MAVORA CONFIGURATION
// ==========================================

const Color primaryBlue = Color(0xFF0875E8);
const Color lightBlue = Color(0xFFDCEEFF);
const Color backgroundBlue = Color(0xFFEAF4FF);

class MavoraApp extends StatelessWidget {
  const MavoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MAVORA',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// Splash screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _openInitialPage();
  }

  Future<void> _openInitialPage() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted || _passwordRecoveryNavigationStarted) return;

    Widget destination = const AuthPage();

    if (_passwordRecoveryPending) {
      _passwordRecoveryPending = false;
      _passwordRecoveryNavigationStarted = true;
      destination = const ForgotPasswordPage(
        openedFromRecoveryLink: true,
      );
    } else if (MavoraSupabase.initialized &&
        MavoraSupabase.client.auth.currentSession != null) {
      try {
        destination = await _destinationForAuthenticatedUser(
          initialProductId: _takePendingSharedProductId(),
        );
      } catch (error) {
        debugPrint('MAVORA session validation failed: $error');
        // Jangan membuka area pengguna jika status akun tidak dapat diverifikasi.
        await _clearInvalidSession();
      }
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  Future<void> _clearInvalidSession() async {
    try {
      await MavoraAuthService().signOut();
    } catch (error) {
      debugPrint('MAVORA could not clear the invalid session: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'assets/images/mavoralogo.jpeg',
          width: 270,
          height: 270,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

// Authentication

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool isLogin = true;
  bool obscurePassword = true;
  bool agreePolicy = false;
  bool isSubmitting = false;
  bool _homeOpened = false;
  StreamSubscription<AuthState>? _authStateSubscription;

  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final nimController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (MavoraSupabase.initialized) {
      _authStateSubscription =
          MavoraSupabase.client.auth.onAuthStateChange.listen(
        (authState) {
          // Saat pengguna membuka tautan verifikasi email, Supabase
          // memulihkan sesi dan mengirim event signedIn.
          if (authState.event == AuthChangeEvent.signedIn && !isSubmitting) {
            _openHomeAfterEmailConfirmation();
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('MAVORA login auth stream error: $error');
        },
      );
    }
  }

  Future<void> _openHomeAfterEmailConfirmation() async {
    if (_homeOpened || !mounted) return;
    try {
      final profile = await MavoraAuthService().getCurrentActiveStudent();
      if (profile != null) _openHome();
    } catch (error) {
      debugPrint('MAVORA email confirmation check failed: $error');
    }
  }

  Future<void> _openHome() async {
    if (_homeOpened || !mounted) return;
    _homeOpened = true;
    try {
      final destination = await _destinationForAuthenticatedUser(
        initialProductId: _takePendingSharedProductId(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    } catch (error) {
      _homeOpened = false;
      if (mounted) showMessage(authErrorMessage(error));
    }
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    nameController.dispose();
    nimController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // Autentikasi dilakukan melalui Supabase Auth.
  Future<void> submitForm() async {
    if (isSubmitting || !formKey.currentState!.validate()) return;

    if (!MavoraSupabase.initialized) {
      showMessage(
        'Koneksi Supabase belum siap. Periksa koneksi internet dan konfigurasi aplikasi.',
      );
      return;
    }

    if (!isLogin && !agreePolicy) {
      showMessage(
        'Silakan setujui Kebijakan Privasi dan Syarat & Ketentuan.',
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final authService = MavoraAuthService();

      if (isLogin) {
        await authService.signInWithNim(
          nim: nimController.text,
          password: passwordController.text,
        );

        if (!mounted) return;
        _openHome();
      } else {
        final hasActiveSession = await authService.signUp(
          nama: nameController.text,
          nim: nimController.text,
          email: emailController.text,
          password: passwordController.text,
        );

        if (!mounted) return;

        if (hasActiveSession) {
          _openHome();
        } else {
          showMessage(
            'Pendaftaran diterima. Periksa kotak masuk dan folder spam email kampus untuk verifikasi akun sebelum masuk ke MAVORA.',
          );
          setState(() {
            isLogin = true;
            agreePolicy = false;
            passwordController.clear();
          });
        }
      }
    } catch (error) {
      if (mounted) showMessage(authErrorMessage(error));
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  void openForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ForgotPasswordPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBlue,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(
                maxWidth: 480,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 28,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MavoraLogo(),

                    const SizedBox(height: 22),

                    Text(
                      isLogin
                          ? 'Selamat datang'
                          : 'Buat akun baru',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      isLogin
                          ? 'Masuk untuk melanjutkan ke MAVORA'
                          : 'Mulai jual beli produk lokal dengan mudah',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Sign In / Sign Up Tab
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F3F3),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          tabButton('Masuk', true),
                          tabButton('Daftar', false),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Halaman Sign Up
                    if (!isLogin) ...[
                      buildField(
                        label: 'Nama',
                        hint: 'Masukkan nama lengkap',
                        icon: Icons.person_outline,
                        controller: nameController,
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: 'NIM',
                        hint: 'Masukkan NIM',
                        icon: Icons.badge_outlined,
                        controller: nimController,
                        keyboard: TextInputType.number,
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: 'Email UMRAH',
                        hint: 'Masukkan email kampus',
                        icon: Icons.email_outlined,
                        controller: emailController,
                        keyboard: TextInputType.emailAddress,
                        email: true,
                      ),

                      const SizedBox(height: 18),
                    ],

                    // Halaman Sign In
                    if (isLogin)
                      buildField(
                        label: 'NIM',
                        hint: 'Masukkan NIM',
                        icon: Icons.person_outline,
                        controller: nimController,
                        keyboard: TextInputType.number,
                      ),

                    if (isLogin)
                      const SizedBox(height: 18),

                    buildField(
                      label: 'Password',
                      hint: 'Masukkan password',
                      icon: Icons.lock_outline,
                      controller: passwordController,
                      password: true,
                    ),

                    // Lupa Password
                    if (isLogin) ...[
                      const SizedBox(height: 10),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: openForgotPassword,
                          child: const Text(
                            'Lupa password?',
                            style: TextStyle(
                              color: primaryBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],

                    // Privacy Policy
                    if (!isLogin) ...[
                      const SizedBox(height: 18),

                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey.shade300,
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: CheckboxListTile(
                            value: agreePolicy,
                            onChanged: (value) {
                              setState(() {
                                agreePolicy = value ?? false;
                              });
                            },
                            controlAffinity:
                                ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            activeColor: primaryBlue,
                            title: const Text(
                              'Saya setuju dengan Kebijakan Privasi dan Syarat & Ketentuan MAVORA.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),

                    // Tombol Submit
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isSubmitting) ...[
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Text(
                              isSubmitting
                                  ? 'Memproses...'
                                  : (isLogin ? 'Masuk' : 'Daftar'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(width: 10),

                            Icon(
                              isLogin
                                  ? Icons.arrow_forward
                                  : Icons.person_add_alt_1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Sign In / Sign Up Tab

  Widget tabButton(String text, bool loginTab) {
    final selected = isLogin == loginTab;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (isSubmitting) return;
          setState(() {
            isLogin = loginTab;
            agreePolicy = false;
            obscurePassword = true;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            vertical: 15,
          ),
          decoration: BoxDecoration(
            color: selected
                ? primaryBlue
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : Colors.grey.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool password = false,
    bool email = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),

        const SizedBox(height: 9),

        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: password && obscurePassword,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '$label wajib diisi';
            }

            if (label == 'NIM' &&
                !MavoraAuthService.isValidNim(value.trim())) {
              return 'NIM harus terdiri dari 10 digit';
            }

            if (email &&
                !MavoraAuthService.isValidCampusEmail(
                  value,
                  nimController.text,
                )) {
              return 'Gunakan email ${nimController.text.trim()}@student.umrah.ac.id';
            }

            if (password && value.length < 6) {
              return 'Password minimal 6 karakter';
            }

            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              icon,
              color: primaryBlue,
            ),
            suffixIcon: password
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.grey,
                    ),
                  )
                : null,
            filled: true,
            fillColor: lightBlue.withValues(alpha: 0.55),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Colors.red,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: primaryBlue,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Halaman Lupa Password

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    this.openedFromRecoveryLink = false,
  });

  /// true ketika halaman dibuka karena Supabase mengembalikan event
  /// AuthChangeEvent.passwordRecovery dari email reset password.
  final bool openedFromRecoveryLink;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final emailFormKey = GlobalKey<FormState>();
  final passwordFormKey = GlobalKey<FormState>();

  // 0 = input email, 1 = tautan terkirim, 2 = password baru, 3 = berhasil.
  late int currentStep;
  bool isSubmitting = false;
  bool obscureNewPassword = true;
  bool obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    currentStep = widget.openedFromRecoveryLink ? 2 : 0;
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> submitEmail() async {
    if (isSubmitting) return;
    if (currentStep == 0 && !emailFormKey.currentState!.validate()) return;
    setState(() => isSubmitting = true);

    try {
      await MavoraAuthService().sendPasswordResetLink(
        emailController.text.trim(),
      );
      if (!mounted) return;

      // Reset flag agar permintaan pemulihan berikutnya dapat membuka halaman
      // ini lagi ketika Supabase mengirim event passwordRecovery.
      _passwordRecoveryPending = false;
      _passwordRecoveryNavigationStarted = false;
      setState(() => currentStep = 1);
      showMessage(
        'Permintaan reset dikirim. Periksa email kampus dan folder Spam.',
      );
    } catch (error) {
      if (mounted) showMessage(authErrorMessage(error));
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  Future<void> changePassword() async {
    if (isSubmitting || !passwordFormKey.currentState!.validate()) return;

    if (passwordController.text != confirmPasswordController.text) {
      showMessage('Konfirmasi password tidak sama.');
      return;
    }

    setState(() => isSubmitting = true);
    try {
      // Halaman ini hanya dibuka setelah Supabase memvalidasi link recovery.
      await MavoraAuthService().updatePassword(passwordController.text);
      if (!mounted) return;
      setState(() => currentStep = 3);
    } catch (error) {
      if (mounted) showMessage(authErrorMessage(error));
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  void backToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundBlue,
      appBar: AppBar(
        backgroundColor: backgroundBlue,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            if (currentStep == 0) {
              Navigator.pop(context);
            } else if (currentStep == 3 ||
                (currentStep == 2 && widget.openedFromRecoveryLink)) {
              backToLogin();
            } else {
              setState(() => currentStep = 0);
            }
          },
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
        ),
        title: const Text(
          'Lupa Password',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: _buildCurrentStep(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (currentStep) {
      case 0:
        return _buildEmailStep();
      case 1:
        return _buildLinkSentStep();
      case 2:
        return _buildNewPasswordStep();
      case 3:
        return _buildSuccessStep();
      default:
        return _buildEmailStep();
    }
  }

  Widget _buildEmailStep() {
    return Form(
      key: emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.lock_reset_rounded, size: 75, color: primaryBlue),
          const SizedBox(height: 20),
          const Text(
            'Atur Ulang Password',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            'Masukkan email kampus UMRAH yang terdaftar. Kami akan mengirimkan tautan untuk membuat password baru.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'Email Kampus UMRAH',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 9),
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email kampus wajib diisi';
              }
              if (!RegExp(r'^[0-9]{10}@student\.umrah\.ac\.id$')
                  .hasMatch(value.trim().toLowerCase())) {
                return 'Gunakan format NIM@student.umrah.ac.id';
              }
              return null;
            },
            decoration: _inputDecoration(
              hint: 'Masukkan email kampus',
              icon: Icons.email_outlined,
            ),
          ),
          const SizedBox(height: 25),
          _primaryButton(
            text: isSubmitting ? 'Mengirim...' : 'Kirim Tautan Reset',
            onPressed: isSubmitting ? null : submitEmail,
            icon: Icons.email_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildLinkSentStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.mark_email_read_outlined,
          size: 78,
          color: primaryBlue,
        ),
        const SizedBox(height: 20),
        const Text(
          'Periksa Email Kamu',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          'Jika alamat tersebut terdaftar, Supabase akan mengirimkan tautan untuk mengatur ulang password ke:',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          emailController.text.trim(),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: primaryBlue,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Buka email dari Supabase, tekan tombol reset password, lalu pilih Mavora ketika Android meminta aplikasi tujuan. Setelah kembali ke Mavora, masukkan password baru.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Tidak melihat email? Periksa folder Spam atau coba kirim ulang setelah beberapa saat.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: Colors.orange.shade800,
          ),
        ),
        const SizedBox(height: 25),
        _primaryButton(
          text: isSubmitting ? 'Mengirim...' : 'Kirim Ulang Tautan',
          onPressed: isSubmitting ? null : submitEmail,
          icon: Icons.refresh_rounded,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => currentStep = 0),
          child: const Text(
            'Ganti Email',
            style: TextStyle(
              color: primaryBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewPasswordStep() {
    return Form(
      key: passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.password_rounded, size: 75, color: primaryBlue),
          const SizedBox(height: 20),
          const Text(
            'Buat Password Baru',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            'Tautan pemulihan berhasil dibuka. Buat password baru untuk akun MAVORA kamu. Gunakan minimal 6 karakter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 30),
          const Text(
            'Password Baru',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 9),
          TextFormField(
            controller: passwordController,
            obscureText: obscureNewPassword,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Password baru wajib diisi';
              }
              if (value.length < 6) return 'Password minimal 6 karakter';
              return null;
            },
            decoration: _inputDecoration(
              hint: 'Masukkan password baru',
              icon: Icons.lock_outline,
            ).copyWith(
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => obscureNewPassword = !obscureNewPassword,
                ),
                icon: Icon(
                  obscureNewPassword ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Konfirmasi Password',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 9),
          TextFormField(
            controller: confirmPasswordController,
            obscureText: obscureConfirmPassword,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Konfirmasi password wajib diisi';
              }
              if (value != passwordController.text) {
                return 'Password tidak sama';
              }
              return null;
            },
            decoration: _inputDecoration(
              hint: 'Ulangi password baru',
              icon: Icons.lock_reset_outlined,
            ).copyWith(
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => obscureConfirmPassword = !obscureConfirmPassword,
                ),
                icon: Icon(
                  obscureConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
          const SizedBox(height: 25),
          _primaryButton(
            text: isSubmitting ? 'Menyimpan...' : 'Simpan Password Baru',
            onPressed: isSubmitting ? null : changePassword,
            icon: Icons.check_circle_outline,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_rounded, size: 90, color: Colors.green),
        const SizedBox(height: 22),
        const Text(
          'Password Berhasil Diubah!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          'Password akun MAVORA kamu berhasil diperbarui. Silakan masuk kembali menggunakan password baru.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 30),
        _primaryButton(
          text: 'Kembali ke Login',
          onPressed: backToLogin,
          icon: Icons.login_rounded,
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: primaryBlue),
      filled: true,
      fillColor: lightBlue.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback? onPressed,
    required IconData icon,
  }) {
    return SizedBox(
      height: 55,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 9),
            Icon(icon, size: 20),
          ],
        ),
      ),
    );
  }
}

class MavoraLogo extends StatelessWidget {
  const MavoraLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset(
          'assets/images/mavoralogo.jpeg',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
