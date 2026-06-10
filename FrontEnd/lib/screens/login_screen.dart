import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Step 1: enter phone
  // Step 2: enter name (first time only)
  // Step 3: enter OTP
  int _step = 1;

  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  bool _isNewUser = false;
  int _resendCountdown = 0;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  // ─── Step 1: Request OTP ──────────────────────────────────────────────────
  Future<void> _requestOTP() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 10) {
      _snack('Please enter a valid mobile number', Colors.red);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.requestOTP(phone: phone);
    if (!mounted) return;

    if (success) {
      // Check if user exists
      final exists = await _checkUserExists(phone);
      setState(() {
        _isNewUser = !exists;
        _step = _isNewUser ? 2 : 3; // New user → ask name, else → OTP
        _startCountdown();
      });
    } else {
      _snack(authProvider.error ?? 'Failed to send OTP', Colors.red);
    }
  }

  Future<bool> _checkUserExists(String phone) async {
    // Try to get profile — if user doesn't exist, loginWithOTP will fail
    // We use a simple heuristic: try request OTP response
    // Backend returns OTP in dev mode, so we just check if phone is registered
    // For now, we'll determine this after OTP verification
    return true; // Assume existing user; if OTP fails with "not found", show name field
  }

  // ─── Step 2: Confirm name (new users) ────────────────────────────────────
  void _confirmName() {
    if (_nameCtrl.text.trim().isEmpty) {
      _snack('Please enter your name', Colors.red);
      return;
    }
    setState(() => _step = 3);
  }

  // ─── Step 3: Verify OTP ───────────────────────────────────────────────────
  Future<void> _verifyOTP() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      _snack('Please enter the 6-digit OTP', Colors.red);
      return;
    }

    final navigator = Navigator.of(context);
    final authProvider = context.read<AuthProvider>();
    final phone = _phoneCtrl.text.trim();

    bool success;

    if (_isNewUser && _nameCtrl.text.trim().isNotEmpty) {
      // Register new user with name
      success = await authProvider.registerWithPhone(
        name: _nameCtrl.text.trim(),
        phone: phone,
        otp: otp,
      );
    } else {
      // Existing user login
      success = await authProvider.loginWithOTP(phone: phone, otp: otp);

      // If user not found, ask for name
      if (!mounted) return;
      if (!success &&
          (authProvider.error?.contains('not found') == true ||
              authProvider.error?.contains('register') == true)) {
        setState(() { _isNewUser = true; _step = 2; });
        _snack('New user — please enter your name', Colors.blue);
        return;
      }
    }

    if (!mounted) return;

    if (success) {
      navigator.pushReplacementNamed('/dashboard');
    } else {
      _snack(authProvider.error ?? 'Verification failed', Colors.red);
    }
  }

  void _startCountdown() {
    setState(() => _resendCountdown = 60);
    _tick();
  }

  void _tick() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _resendCountdown > 0) {
        setState(() => _resendCountdown--);
        _tick();
      }
    });
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              // Logo / App name
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.card_giftcard,
                          size: 48, color: Colors.blue.shade600),
                    ),
                    const SizedBox(height: 16),
                    Text('Invitation App',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Step indicator
              _buildStepIndicator(),
              const SizedBox(height: 32),

              // Step content
              if (_step == 1) _buildPhoneStep(),
              if (_step == 2) _buildNameStep(),
              if (_step == 3) _buildOTPStep(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final steps = _isNewUser
        ? ['Mobile', 'Your Name', 'OTP']
        : ['Mobile', 'OTP'];
    final currentStep = _isNewUser ? _step : (_step == 3 ? 2 : 1);

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          return Expanded(
            child: Container(
              height: 2,
              color: (i ~/ 2) < currentStep - 1
                  ? Colors.blue
                  : Colors.grey.shade300,
            ),
          );
        }
        final idx = i ~/ 2;
        final done = idx < currentStep - 1;
        final active = idx == currentStep - 1;
        return Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? Colors.blue
                    : active
                        ? Colors.blue.shade600
                        : Colors.grey.shade200,
              ),
              child: Center(
                child: done
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text('${idx + 1}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : Colors.grey)),
              ),
            ),
            const SizedBox(height: 4),
            Text(steps[idx],
                style: TextStyle(
                    fontSize: 10,
                    color: active ? Colors.blue : Colors.grey)),
          ],
        );
      }),
    );
  }

  // ─── Step 1: Phone ────────────────────────────────────────────────────────
  Widget _buildPhoneStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Enter your mobile number',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('We\'ll send you a one-time password',
            style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 24),
        TextField(
          controller: _phoneCtrl,
          decoration: InputDecoration(
            labelText: 'Mobile Number',
            hintText: '+91 98765 43210',
            prefixIcon: const Icon(Icons.phone),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          keyboardType: TextInputType.phone,
          autofocus: true,
          onSubmitted: (_) => _requestOTP(),
        ),
        const SizedBox(height: 24),
        Consumer<AuthProvider>(
          builder: (_, auth, __) => SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: auth.isLoading ? null : _requestOTP,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Send OTP', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Step 2: Name (new users) ─────────────────────────────────────────────
  Widget _buildNameStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Welcome! What\'s your name?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('This is your first time — please tell us your name',
            style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 24),
        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: 'Your Name',
            hintText: 'e.g. Rahul Sharma',
            prefixIcon: const Icon(Icons.person),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          textCapitalization: TextCapitalization.words,
          autofocus: true,
          onSubmitted: (_) => _confirmName(),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _confirmName,
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Continue', style: TextStyle(fontSize: 16)),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () => setState(() { _step = 1; _isNewUser = false; }),
            child: const Text('← Change number'),
          ),
        ),
      ],
    );
  }

  // ─── Step 3: OTP ──────────────────────────────────────────────────────────
  Widget _buildOTPStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Enter OTP',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            children: [
              const TextSpan(text: 'Code sent to '),
              TextSpan(
                text: _phoneCtrl.text,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _otpCtrl,
          decoration: InputDecoration(
            labelText: '6-digit OTP',
            hintText: '• • • • • •',
            prefixIcon: const Icon(Icons.security),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            counterText: '',
          ),
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, letterSpacing: 8),
          onSubmitted: (_) => _verifyOTP(),
        ),
        const SizedBox(height: 24),
        Consumer<AuthProvider>(
          builder: (_, auth, __) => SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: auth.isLoading ? null : _verifyOTP,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Verify & Login',
                      style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: _resendCountdown > 0
              ? Text('Resend OTP in ${_resendCountdown}s',
                  style: TextStyle(color: Colors.grey.shade500))
              : TextButton(
                  onPressed: () {
                    setState(() { _step = 1; _otpCtrl.clear(); });
                  },
                  child: const Text('Resend OTP'),
                ),
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() { _step = 1; _otpCtrl.clear(); }),
            child: const Text('← Change number'),
          ),
        ),
      ],
    );
  }
}
