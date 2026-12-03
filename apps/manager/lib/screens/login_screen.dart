import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    // 1. Validate the form
    if (_formKey.currentState!.validate()) {
      // 2. If valid, show a message (replace with actual login logic)
      final email = _emailController.text;
      final password = _passwordController.text;

      // --- TODO: IMPLEMENT YOUR ACTUAL LOGIN LOGIC HERE ---
      print('Attempting login with Email: $email, Password: $password');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Login successful! (Placeholder)'),
        ),
      );
    } else {
      // 3. If invalid, show an error message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Please correct the errors in the form.'),
        ),
      );
    }
  }

  // Placeholder functions for social logins and links
  void _handleGoogleSignIn() {
    // --- TODO: IMPLEMENT GOOGLE SIGN-IN LOGIC ---
    print('Google Sign-In Clicked');
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Sign-In logic goes here.')));
  }

  void _handleFacebookSignIn() {
    // --- TODO: IMPLEMENT FACEBOOK SIGN-IN LOGIC ---
    print('Facebook Sign-In Clicked');
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Facebook Sign-In logic goes here.')));
  }

  void _handleOutlookSignIn() {
    // --- TODO: IMPLEMENT OUTLOOK/MICROSOFT SIGN-IN LOGIC ---
    print('Outlook Sign-In Clicked');
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outlook Sign-In logic goes here.')));
  }

  void _handleCreateAccount() {
    // --- TODO: NAVIGATE TO THE CREATE ACCOUNT SCREEN ---
    print('Create Account Clicked');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Navigate to Create Account screen logic goes here.')));
  }

  void _handleForgotPassword() {
    // --- TODO: NAVIGATE TO THE FORGOT PASSWORD SCREEN ---
    print('Forgot Password Clicked');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Navigate to Forgot Password screen logic goes here.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        // Use a LayoutBuilder for responsiveness
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              width: constraints.maxWidth > 500 ? 500 : constraints.maxWidth,
              padding: const EdgeInsets.all(24.0),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Logo and Title
                      const Text(
                        'Welcome Back!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to continue to OdontoBit',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 40),

                      // 2. Email Field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                            return 'Please enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // 3. Password Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() {
                                _isPasswordVisible = !_isPasswordVisible;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters long';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // 4. Login Button
                      ElevatedButton(
                        onPressed: _handleLogin,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'LOG IN',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 5. Divider with "OR"
                      const Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: Text('OR',
                                style: TextStyle(color: Colors.grey)),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 6. Social Login Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildSocialButton(
                              icon: FontAwesomeIcons.google,
                              onPressed: _handleGoogleSignIn),
                          const SizedBox(width: 20),
                          _buildSocialButton(
                              icon: FontAwesomeIcons.facebook,
                              onPressed: _handleFacebookSignIn),
                          const SizedBox(width: 20),
                          _buildSocialButton(
                              icon: FontAwesomeIcons.microsoft,
                              onPressed: _handleOutlookSignIn),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // 7. Footer Links (Create Account & Forgot Password)
                      Text.rich(
                        TextSpan(
                          text: "Don't have an account? ",
                          style: TextStyle(color: Colors.grey[700]),
                          children: [
                            TextSpan(
                              text: 'Create one',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = _handleCreateAccount,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text.rich(
                        TextSpan(
                          text: 'Forgot your password? ',
                          style: TextStyle(color: Colors.grey[700]),
                          children: [
                            TextSpan(
                              text: 'Recover it',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = _handleForgotPassword,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Helper widget for building social login buttons
  Widget _buildSocialButton({required IconData icon, required VoidCallback onPressed}) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(16),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: FaIcon(
        icon,
        size: 24,
        color: Colors.grey[800],
      ),
    );
  }
}