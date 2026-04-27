import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../game/screens/home/game_dashboard.dart';
import 'database_service.dart';
import 'game_manager.dart';
import 'splash_screen.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = FirebaseAuth.instance;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  final _usernameFocus = FocusNode();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLogin = true;
  bool _isLoading = false;
  
  String? _emailError;
  String? _passError;
  String? _usernameError;
  String? _generalError;

  Future<void> _submit() async {
    setState(() {
      _isLoading = true;
      _emailError = null;
      _passError = null;
      _usernameError = null;
      _generalError = null;
    });

    if (!_formKey.currentState!.validate()) {
      setState(() => _isLoading = false);
      return;
    }
    
    try {
      if (_isLogin) {
        final credential = await _auth.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
        
        if (credential.user != null) {
          await DatabaseService.instance.setLastLoggedInUid(credential.user!.uid);
          await GameManager.instance.initializeWithPlayer(credential.user!.uid);
        }
      } else {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
        
        if (credential.user != null) {
          await DatabaseService.instance.setLastLoggedInUid(credential.user!.uid);
          await GameManager.instance.createNewPlayer(
            uid: credential.user!.uid,
            email: _emailCtrl.text.trim(),
            username: _usernameCtrl.text.trim(),
          );
        }
      }
      
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const GameDashboard(),
          ),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          switch (e.code) {
            case 'invalid-email':
            case 'user-not-found':
              _emailError = 'Email not found or invalid format';
              break;
            case 'wrong-password':
            case 'invalid-credential':
              _generalError = 'Invalid email or password';
              break;
            case 'email-already-in-use':
              _emailError = 'Email already registered';
              break;
            case 'weak-password':
              _passError = 'Password too weak';
              break;
            default:
              _generalError = e.message ?? 'Authentication failed';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _generalError = 'An unexpected error occurred';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _usernameCtrl.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _usernameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: _buildAuthUI(),
    );
  }

  Widget _buildAuthUI() {
    return Container(
      color: const Color(0xFF0F172A), 
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: AppTheme.ambientDecoration(Colors.indigoAccent),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Icon(Icons.school, size: 250, color: Colors.white.withOpacity(0.02)),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildHUDLogo(),
                    
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.glassCardDeep.copyWith(
                        color: const Color(0xFF1E293B).withOpacity(0.8),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isLogin ? 'WELCOME BACK' : 'CREATE ACCOUNT',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Container(
                                width: double.infinity,
                                height: 3,
                                decoration: AppTheme.tagDecoration(Colors.blueAccent).copyWith(
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            
                            if (!_isLogin) ...[
                              _buildTechField(
                                controller: _usernameCtrl,
                                focusNode: _usernameFocus,
                                label: 'USERNAME',
                                icon: Icons.person_outline,
                                hint: 'username',
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_emailFocus),
                                errorText: _usernameError,
                                validator: (v) {
                                  if (v?.isEmpty ?? true) return 'Username cannot be empty';
                                  if (v!.contains(RegExp(r'[^\w]'))) return 'No spaces or special characters allowed';
                                  if (v.length < 3) return 'Minimal 3 characters';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                            
                            _buildTechField(
                              controller: _emailCtrl,
                              focusNode: _emailFocus,
                              label: 'EMAIL',
                              icon: Icons.alternate_email,
                              hint: 'example@gmail.com',
                              type: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_passFocus),
                              errorText: _emailError,
                              validator: (v) {
                                if (v?.isEmpty ?? true) return 'Email is required';
                                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v!)) {
                                  return 'Invalid email format';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            
                            _PasswordTextField(
                              controller: _passCtrl,
                              focusNode: _passFocus,
                              label: 'PASSWORD',
                              hint: '********',
                              errorText: _passError,
                              isLogin: _isLogin,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                            ),
                            
                            if (_generalError != null) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  _generalError!,
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            
                            const SizedBox(height: 40),
                            
                            _buildHUDButton(
                              onPressed: _isLoading ? null : _submit,
                              label: _isLogin ? 'SIGN IN' : 'SIGN UP',
                              isLoading: _isLoading,
                            ),
                            const SizedBox(height: 12),
                            
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isLogin ? "Don't Have an Account? " : "Already Registered? ",
                                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 0),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    foregroundColor: Colors.blueAccent,
                                  ),
                                  onPressed: _isLoading ? null : () {
                                    setState(() {
                                      _isLogin = !_isLogin;
                                      _emailError = null;
                                      _passError = null;
                                      _usernameError = null;
                                    });
                                  },
                                  child: Text(
                                    _isLogin ? 'Sign Up' : 'Sign In',
                                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5, fontSize: 13),
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }

  Widget _buildHUDLogo() {
    return Image.asset(
      'assets/images/app_logo.png',
      width: 192,
      height: 192,
      fit: BoxFit.contain,
    );
  }

  Widget _buildTechField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
    void Function(String)? onFieldSubmitted,
    bool isObscure = false,
    Widget? suffixIcon,
    TextInputType type = TextInputType.text,
    String? errorText,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "> $label",
          style: const TextStyle(color: Colors.blueAccent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          obscureText: isObscure,
          keyboardType: type,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 13),
            prefixIcon: Icon(icon, color: Colors.white24, size: 18),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.black.withOpacity(0.2),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
            ),
            errorText: errorText,
            errorStyle: const TextStyle(fontSize: 10, color: Colors.redAccent),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildHUDButton({required VoidCallback? onPressed, required String label, bool isLoading = false}) {
    return Container(
      height: 54,
      decoration: AppTheme.glassCard.copyWith(
        color: Colors.transparent,
        border: Border.all(color: Colors.transparent),
        boxShadow: [
          if (onPressed != null)
            BoxShadow(color: Colors.blueAccent.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white.withOpacity(0.05),
          disabledForegroundColor: Colors.white24,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
      ),
    );
  }
}

class _PasswordTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? errorText;
  final bool isLogin;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;

  const _PasswordTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.isLogin,
    this.errorText,
    this.focusNode,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  @override
  State<_PasswordTextField> createState() => _PasswordTextFieldState();
}

class _PasswordTextFieldState extends State<_PasswordTextField> {
  bool _isObscure = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "> ${widget.label}",
          style: const TextStyle(color: Colors.blueAccent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onFieldSubmitted,
          obscureText: _isObscure,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 13),
            prefixIcon: const Icon(Icons.lock_outline, color: Colors.white24, size: 18),
            suffixIcon: IconButton(
              icon: Icon(
                _isObscure ? Icons.visibility_off : Icons.visibility,
                color: Colors.white24,
                size: 18,
              ),
              onPressed: () => setState(() => _isObscure = !_isObscure),
            ),
            filled: true,
            fillColor: Colors.black.withOpacity(0.2),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
            ),
            errorText: widget.errorText,
            errorStyle: const TextStyle(fontSize: 10, color: Colors.redAccent),
          ),
          validator: (v) {
            if (v?.isEmpty ?? true) return 'Password is required';
            if (!widget.isLogin && (v!.length < 6)) {
              return 'Minimal 6 characters';
            }
            return null;
          },
        ),
      ],
    );
  }

}
