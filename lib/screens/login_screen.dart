
import 'package:flutter/material.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color red = Color(0xFFFF101C);
  static const Color background = Color(0xFF050505);
  static const Color panel = Color(0xFF101014);

  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool isLogin = true;
  bool rememberMe = true;
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void switchMode(bool login) {
    setState(() {
      isLogin = login;
    });
  }

  void continueToHome() {
    if (!formKey.currentState!.validate()) return;

    if (!isLogin &&
        passwordController.text != confirmController.text) {
      showMessage('Passwords do not match.');
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(),
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: panel,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _hero(),
                _formPanel(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return SizedBox(
      height: 345,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            isLogin
                ? 'assets/images/rkaan_login_hero.png'
                : 'assets/images/rkaan_signup_hero.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: const Color(0xFF180609),
                child: const Center(
                  child: Icon(
                    Icons.shield,
                    color: red,
                    size: 100,
                  ),
                ),
              );
            },
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xFF050505),
                ],
                stops: [0.0, 0.72, 1.0],
              ),
            ),
          ),
          if (!isLogin)
            Positioned(
              left: 10,
              top: 8,
              child: IconButton(
                onPressed: () => switchMode(true),
                icon: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _formPanel() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, -2, 20, 0),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: red.withOpacity(0.8),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: red.withOpacity(0.12),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            isLogin ? 'Welcome Back' : 'Create Account',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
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
          const SizedBox(height: 23),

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
            const SizedBox(height: 11),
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
            const SizedBox(height: 11),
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

          const SizedBox(height: 11),

          _field(
            controller: passwordController,
            hint: isLogin ? 'Password' : 'Create Password',
            icon: Icons.lock,
            obscure: hidePassword,
            suffix: IconButton(
              onPressed: () {
                setState(() => hidePassword = !hidePassword);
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
            const SizedBox(height: 11),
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
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: rememberMe,
                    activeColor: red,
                    checkColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    onChanged: (value) {
                      setState(() {
                        rememberMe = value ?? false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Remember Me',
                  style: TextStyle(fontSize: 12),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    showMessage(
                      'Password recovery will be enabled with Firebase.',
                    );
                  },
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      color: red,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          _primaryButton(),
          const SizedBox(height: 18),
          _orDivider(),
          const SizedBox(height: 16),
          _socialButtons(),
          const SizedBox(height: 19),

          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                isLogin
                    ? "Don't have an account? "
                    : 'Already have an account? ',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
              GestureDetector(
                onTap: () => switchMode(!isLogin),
                child: Text(
                  isLogin ? 'Sign Up →' : 'Login →',
                  style: const TextStyle(
                    color: red,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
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
                    fontSize: 11,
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
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          color: Colors.white,
          size: 21,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF151519),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF45454A),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF45454A),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: red,
            width: 1.4,
          ),
        ),
        errorStyle: const TextStyle(fontSize: 10),
      ),
    );
  }

  Widget _primaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFF2530),
              Color(0xFFDC000B),
            ],
          ),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(
              color: red.withOpacity(0.3),
              blurRadius: 12,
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
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isLogin ? 'Login' : 'Sign Up',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward, size: 23),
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
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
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
            child: const Text(
              'G',
              style: TextStyle(
                color: Color(0xFF4285F4),
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            label: 'Google',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _socialButton(
            child: const Icon(
              Icons.apple,
              color: Colors.white,
              size: 27,
            ),
            label: 'Apple',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _socialButton(
            child: const Text(
              'f',
              style: TextStyle(
                color: Color(0xFF1877F2),
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
            label: 'Facebook',
          ),
        ),
      ],
    );
  }

  Widget _socialButton({
    required Widget child,
    required String label,
  }) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: () {
          showMessage(
            '$label sign-in will be enabled after authentication setup.',
          );
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFF151519),
          side: const BorderSide(color: Color(0xFF45454A)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: child,
      ),
    );
  }
}
