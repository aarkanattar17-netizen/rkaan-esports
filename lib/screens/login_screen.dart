
import 'package:flutter/material.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color red = Color(0xFFFF101C);
  static const Color dark = Color(0xFF050506);
  static const Color panel = Color(0xFF101014);

  final formKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final confirmController = TextEditingController();

  bool isLogin = true;
  bool rememberMe = true;
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    nameController.dispose();
    emailController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void switchMode(bool login) {
    setState(() {
      isLogin = login;
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: panel,
        content: Text(message),
      ),
    );
  }

  void continueToHome() {
    if (!formKey.currentState!.validate()) return;

    if (!isLogin &&
        passwordController.text != confirmController.text) {
      showMessage('Passwords do not match.');
      return;
    }

    // Demo navigation. Real authentication will be added later.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark,
      body: SafeArea(
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _brandHeader(),
                _formPanel(),
                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandHeader() {
    return SizedBox(
      height: 315,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: BattlefieldPainter(),
            ),
          ),
          Positioned(
            top: 18,
            child: Icon(
              Icons.shield,
              size: 150,
              color: const Color(0xFFB9000B),
              shadows: [
                Shadow(
                  color: red.withOpacity(0.5),
                  blurRadius: 35,
                ),
              ],
            ),
          ),
          Positioned(
            top: 42,
            child: Icon(
              Icons.workspace_premium,
              size: 65,
              color: red,
              shadows: [
                Shadow(
                  color: red.withOpacity(0.9),
                  blurRadius: 20,
                ),
              ],
            ),
          ),
          Positioned(
            top: 155,
            child: ShaderMask(
              shaderCallback: (bounds) {
                return const LinearGradient(
                  colors: [
                    Colors.white,
                    Color(0xFFBFC3CC),
                    Color(0xFF777B85),
                  ],
                ).createShader(bounds);
              },
              child: const Text(
                'RKAAN',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  color: Colors.white,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          Positioned(
            top: 215,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 35, height: 2, color: red),
                const SizedBox(width: 10),
                const Text(
                  'E S P O R T S',
                  style: TextStyle(
                    color: red,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(width: 10),
                Container(width: 35, height: 2, color: red),
              ],
            ),
          ),
          const Positioned(
            bottom: 28,
            child: Row(
              children: [
                Text(
                  'PLAY',
                  style: TextStyle(
                    color: Colors.white,
                    letterSpacing: 4,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 12),
                Icon(Icons.circle, color: red, size: 7),
                SizedBox(width: 12),
                Text(
                  'COMPETE',
                  style: TextStyle(
                    color: Colors.white,
                    letterSpacing: 4,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 12),
                Icon(Icons.circle, color: red, size: 7),
                SizedBox(width: 12),
                Text(
                  'WIN',
                  style: TextStyle(
                    color: Colors.white,
                    letterSpacing: 4,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(20, 23, 20, 24),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(
          color: red.withOpacity(0.85),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: red.withOpacity(0.13),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            isLogin ? 'Welcome Back' : 'Create Account',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            isLogin
                ? 'Login to continue your journey'
                : 'Join RKAAN Esports and start your journey',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),

          if (!isLogin) ...[
            _field(
              controller: nameController,
              hint: 'Full Name',
              icon: Icons.person,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your full name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
          ],

          _field(
            controller: phoneController,
            hint: 'Mobile Number',
            icon: Icons.phone_android,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null ||
                  !RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
                return 'Enter a valid 10-digit mobile number';
              }
              return null;
            },
          ),

          if (!isLogin) ...[
            const SizedBox(height: 12),
            _field(
              controller: emailController,
              hint: 'Email Address (Optional)',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value != null &&
                    value.trim().isNotEmpty &&
                    !value.contains('@')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
          ],

          const SizedBox(height: 12),

          _field(
            controller: passwordController,
            hint: isLogin ? 'Password' : 'Create Password',
            icon: Icons.lock,
            obscure: hidePassword,
            suffix: IconButton(
              onPressed: () {
                setState(() {
                  hidePassword = !hidePassword;
                });
              },
              icon: Icon(
                hidePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.white70,
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),

          if (!isLogin) ...[
            const SizedBox(height: 12),
            _field(
              controller: confirmController,
              hint: 'Confirm Password',
              icon: Icons.lock,
              obscure: hideConfirmPassword,
              suffix: IconButton(
                onPressed: () {
                  setState(() {
                    hideConfirmPassword = !hideConfirmPassword;
                  });
                },
                icon: Icon(
                  hideConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: Colors.white70,
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Confirm your password';
                }
                if (value != passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
          ],

          if (isLogin) ...[
            const SizedBox(height: 13),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  activeColor: red,
                  onChanged: (value) {
                    setState(() {
                      rememberMe = value ?? false;
                    });
                  },
                ),
                const Text(
                  'Remember Me',
                  style: TextStyle(color: Colors.white),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    showMessage(
                      'Password recovery will be enabled later.',
                    );
                  },
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(color: red),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 15),
          _mainButton(),
          const SizedBox(height: 22),
          _orDivider(),
          const SizedBox(height: 18),
          _socialButtons(),
          const SizedBox(height: 20),

          Wrap(
            alignment: WrapAlignment.center,
            children: [
              Text(
                isLogin
                    ? "Don't have an account? "
                    : 'Already have an account? ',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
              GestureDetector(
                onTap: () => switchMode(!isLogin),
                child: Text(
                  isLogin ? 'Sign Up →' : 'Login →',
                  style: const TextStyle(
                    color: red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          if (!isLogin) ...[
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white70,
                  size: 18,
                ),
                SizedBox(width: 8),
                Text(
                  'Your data is safe with us',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Colors.white54,
          fontSize: 14,
        ),
        prefixIcon: Icon(
          icon,
          color: Colors.white,
          size: 22,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF151519),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFF48484E),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFF48484E),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: red,
            width: 1.5,
          ),
        ),
        errorStyle: const TextStyle(fontSize: 10),
      ),
    );
  }

  Widget _mainButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFF2632),
              Color(0xFFD9000A),
            ],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: red.withOpacity(0.3),
              blurRadius: 15,
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: continueToHome,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isLogin ? 'Login' : 'Sign Up',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.arrow_forward, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orDivider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: Colors.white30)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'or',
            style: TextStyle(color: Colors.white70),
          ),
        ),
        Expanded(child: Divider(color: Colors.white30)),
      ],
    );
  }

  Widget _socialButtons() {
    return Row(
      children: [
        Expanded(
          child: _socialButton(
            label: 'Google',
            child: const Text(
              'G',
              style: TextStyle(
                color: Color(0xFF4285F4),
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _socialButton(
            label: 'Apple',
            child: const Icon(
              Icons.apple,
              color: Colors.white,
              size: 29,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _socialButton(
            label: 'Facebook',
            child: const Text(
              'f',
              style: TextStyle(
                color: Color(0xFF1877F2),
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _socialButton({
    required String label,
    required Widget child,
  }) {
    return SizedBox(
      height: 55,
      child: OutlinedButton(
        onPressed: () {
          showMessage(
            '$label sign-in will be enabled after authentication setup.',
          );
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFF151519),
          side: const BorderSide(
            color: Color(0xFF48484E),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: child,
      ),
    );
  }
}

class BattlefieldPainter extends CustomPainter {
  static const Color red = Color(0xFFFF101C);

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF160406),
          Color(0xFF090607),
          Color(0xFF050506),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      backgroundPaint,
    );

    final glowPaint = Paint()
      ..color = red.withOpacity(0.12)
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        35,
      );

    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.35),
      95,
      glowPaint,
    );

    final linePaint = Paint()
      ..color = red.withOpacity(0.65)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final topLeft = Path();
    topLeft.moveTo(0, 0);
    topLeft.lineTo(size.width * 0.18, 0);
    topLeft.lineTo(0, size.height * 0.20);

    final topRight = Path();
    topRight.moveTo(size.width, 0);
    topRight.lineTo(size.width * 0.82, 0);
    topRight.lineTo(size.width, size.height * 0.20);

    canvas.drawPath(topLeft, linePaint);
    canvas.drawPath(topRight, linePaint);

    final mountainPaint = Paint()
      ..color = const Color(0xFF21090C);

    final mountains = Path();
    mountains.moveTo(0, size.height * 0.83);
    mountains.lineTo(size.width * 0.15, size.height * 0.70);
    mountains.lineTo(size.width * 0.30, size.height * 0.82);
    mountains.lineTo(size.width * 0.46, size.height * 0.72);
    mountains.lineTo(size.width * 0.62, size.height * 0.82);
  
