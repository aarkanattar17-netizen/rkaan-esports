import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final confirmController = TextEditingController();

  bool isLogin = true;
  bool rememberMe = true;
  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    phoneController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: panel,
        content: Text(message),
      ),
    );
  }

  Future<void> handleAuthentication() async {
    if (isLoading) return;
    if (!formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;

    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final user = credential.user;

        if (user == null) {
          throw Exception('Account creation failed.');
        }

        await user.updateDisplayName(nameController.text.trim());

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'uid': user.uid,
          'name': nameController.text.trim(),
          'email': email,
          'phone': phoneController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Recreate a basic player profile if the Firestore document is missing.
      // This also repairs accounts created in Authentication when an earlier
      // profile save failed. Do not add role/accountStatus here: player rules
      // intentionally reserve those fields for trusted admin operations.
      final authenticatedUser = FirebaseAuth.instance.currentUser;
      if (authenticatedUser != null) {
        final profileRef = FirebaseFirestore.instance
            .collection('users')
            .doc(authenticatedUser.uid);

        final profileSnapshot = await profileRef.get();

        if (!profileSnapshot.exists) {
          await profileRef.set({
            'uid': authenticatedUser.uid,
            'name': (authenticatedUser.displayName ?? '').trim(),
            'email': authenticatedUser.email ?? email,
            'phone': isLogin ? '' : phoneController.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeScreen(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered. Please log in.';
          break;
        case 'invalid-email':
          message = 'Enter a valid email address.';
          break;
        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          message = 'Incorrect email or password.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        case 'network-request-failed':
          message = 'Check your internet connection.';
          break;
        case 'operation-not-allowed':
          message = 'Email/Password sign-in is not enabled in Firebase.';
          break;
        default:
          message = e.message ?? 'Authentication failed.';
      }

      showMessage(message);
    } on FirebaseException catch (e) {
      showMessage(
        'Firebase profile saving failed (${e.code}). '
        'Please check Firestore setup and security rules.',
      );
    } catch (e) {
      showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim().toLowerCase();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showMessage('Enter your email address first.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      showMessage('Password reset email sent. Check your inbox.');
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? 'Could not send reset email.');
    } catch (_) {
      showMessage('Something went wrong. Please try again.');
    }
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
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF210609),
                    Color(0xFF100407),
                    Color(0xFF050506),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 35,
            child: Container(
              width: 190,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: red.withOpacity(0.20),
                    blurRadius: 65,
                    spreadRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.shield,
                size: 145,
                color: Color(0xFFB9000B),
              ),
            ),
          ),
          Positioned(
            top: 52,
            child: Icon(
              Icons.workspace_premium,
              size: 65,
              color: red,
              shadows: [
                Shadow(
                  color: red,
                  blurRadius: 22,
                ),
              ],
            ),
          ),
          Positioned(
            top: 165,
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
                  color: Colors.white,
                  fontSize: 47,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          Positioned(
            top: 220,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 30, height: 2, color: red),
                const SizedBox(width: 9),
                const Text(
                  'E S P O R T S',
                  style: TextStyle(
                    color: red,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(width: 9),
                Container(width: 30, height: 2, color: red),
              ],
            ),
          ),
          const Positioned(
            bottom: 28,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PLAY',
                  style: TextStyle(
                    color: Colors.white,
                    letterSpacing: 3,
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
                    letterSpacing: 3,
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
                    letterSpacing: 3,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 2,
              color: red.withOpacity(0.55),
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
        border: Border.all(color: red, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: red.withOpacity(0.12),
            blurRadius: 22,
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
            controller: emailController,
            hint: 'Email Address',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              final email = value?.trim() ?? '';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(email)) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),

          if (!isLogin) ...[
            const SizedBox(height: 12),
            _field(
              controller: phoneController,
              hint: 'Mobile Number',
              icon: Icons.phone_android,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null ||
                    !RegExp(r'^[6-9][0-9]{9}$').hasMatch(value.trim())) {
                  return 'Enter a valid 10-digit mobile number';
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
            const SizedBox(height: 12),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  activeColor: red,
                  onChanged: (value) {
                    setState(() => rememberMe = value ?? false);
                  },
                ),
                const Text(
                  'Remember Me',
                  style: TextStyle(color: Colors.white),
                ),
                const Spacer(),
                TextButton(
                  onPressed: isLoading ? null : resetPassword,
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
                onTap: isLoading
                    ? null
                    : () {
                        setState(() {
                          isLogin = !isLogin;
                          formKey.currentState?.reset();
                        });
                      },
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
        prefixIcon: Icon(icon, color: Colors.white, size: 22),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF151519),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF48484E)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF48484E)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: red, width: 1.5),
        ),
        errorStyle: const TextStyle(fontSize: 10),
      ),
    );
  }

  Widget _mainButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: isLoading ? null : handleAuthentication,
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          disabledBackgroundColor: red.withOpacity(0.5),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 8,
          shadowColor: red.withOpacity(0.3),
        ),
        child: isLoading
            ? const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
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
            '$label sign-in is not enabled yet. Please use email and password.',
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
