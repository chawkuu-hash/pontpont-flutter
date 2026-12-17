import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController(text: 'Mandalay');
  final _address = TextEditingController();
  bool _register = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final success = _register
        ? await auth.register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _password.text,
            city: _city.text.trim(),
            address: _address.text.trim(),
          )
        : await auth.login(_email.text.trim(), _password.text);
    if (success && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      backgroundColor: const Color(0xFF160A04),
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF241306), Color(0xFF0B0502), Color(0xFF351A08)],
              ),
            ),
          ),
          const Positioned(top: 48, left: -48, child: _BagWatermark(rotation: -0.18)),
          const Positioned(top: 240, right: -52, child: _BagWatermark(rotation: 0.14)),
          const Positioned(bottom: 80, left: -40, child: _BagWatermark(rotation: -0.08)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset * 0.12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/pontpont_logo.jpg',
                        height: 112,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'WELCOME TO LUXURY',
                        style: TextStyle(
                          color: Color(0xFFFFD66B),
                          fontSize: 12,
                          letterSpacing: 5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                        decoration: BoxDecoration(
                          color: const Color(0xF0261409),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xD9FFD66B),
                            width: 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x9A000000),
                              blurRadius: 34,
                              offset: Offset(0, 18),
                            ),
                            BoxShadow(
                              color: Color(0x38FFD66B),
                              blurRadius: 18,
                              spreadRadius: -8,
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _AuthTab(
                                      label: 'Sign In',
                                      selected: !_register,
                                      onTap: () => setState(() => _register = false),
                                    ),
                                  ),
                                  Expanded(
                                    child: _AuthTab(
                                      label: 'Sign Up',
                                      selected: _register,
                                      onTap: () => setState(() => _register = true),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                _register ? 'Create Account' : 'Sign In',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _register
                                    ? 'Join our exclusive collection'
                                    : 'Access your exclusive collection',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFFC8BDAF),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 22),
                              if (_register) ...[
                                _LuxuryField(
                                  controller: _name,
                                  label: 'Full Name',
                                  hint: 'Your name',
                                  icon: Icons.person_outline,
                                  requiredField: true,
                                ),
                                const SizedBox(height: 14),
                              ],
                              _LuxuryField(
                                controller: _email,
                                label: 'Email Address',
                                hint: 'Enter your email',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                requiredField: true,
                                validator: (value) => value == null ||
                                        !value.contains('@')
                                    ? 'Enter a valid email'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              _LuxuryField(
                                controller: _password,
                                label: 'Password',
                                hint: '••••••••',
                                icon: Icons.lock_outline,
                                obscureText: _obscurePassword,
                                requiredField: true,
                                suffix: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword =
                                        !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: const Color(0xFFFFD66B),
                                  ),
                                ),
                                validator: (value) =>
                                    value == null || value.length < 6
                                        ? 'At least 6 characters'
                                        : null,
                              ),
                              if (_register) ...[
                                const SizedBox(height: 14),
                                _LuxuryField(
                                  controller: _phone,
                                  label: 'Phone Number',
                                  hint: '09xxxxxxxx',
                                  icon: Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  requiredField: true,
                                ),
                                const SizedBox(height: 14),
                                _LuxuryField(
                                  controller: _city,
                                  label: 'City',
                                  hint: 'Mandalay',
                                  icon: Icons.location_city_outlined,
                                ),
                                const SizedBox(height: 14),
                                _LuxuryField(
                                  controller: _address,
                                  label: 'Address',
                                  hint: 'Enter address',
                                  icon: Icons.location_on_outlined,
                                  maxLines: 2,
                                ),
                              ],
                              if (!_register)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {},
                                    child: const Text(
                                      'Forgot Password?',
                                      style: TextStyle(
                                        color: Color(0xFFFFD66B),
                                      ),
                                    ),
                                  ),
                                ),
                              if (auth.error != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  auth.error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFFF9B8C),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              FilledButton(
                                onPressed: auth.isLoading ? null : _submit,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(54),
                                  backgroundColor: const Color(0xFFFFC928),
                                  foregroundColor: const Color(0xFF241407),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: auth.isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        _register ? 'SIGN UP' : 'SIGN IN',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 14),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _register = !_register),
                                child: Text(
                                  _register
                                      ? 'Already have an account? Sign In'
                                      : "Don't have an account? Sign Up",
                                  style: const TextStyle(
                                    color: Color(0xFFFFD66B),
                                  ),
                                ),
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
        ],
      ),
    );
  }
}

class _BagWatermark extends StatelessWidget {
  const _BagWatermark({required this.rotation});
  final double rotation;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: rotation,
        child: const Icon(
          Icons.shopping_bag_outlined,
          size: 170,
          color: Color(0x12D4A353),
        ),
      );
}

class _AuthTab extends StatelessWidget {
  const _AuthTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? const Color(0xFFFFC928)
                    : const Color(0x33D7B56D),
                width: selected ? 2 : 1,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFFFD66B) : const Color(0xFF9A8D80),
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      );
}

class _LuxuryField extends StatelessWidget {
  const _LuxuryField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.requiredField = false,
    this.validator,
    this.suffix,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool requiredField;
  final String? Function(String?)? validator;
  final Widget? suffix;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white),
            validator: validator ??
                (requiredField
                    ? (value) => value == null || value.trim().isEmpty
                        ? 'Required'
                        : null
                    : null),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF91867B)),
              prefixIcon: Icon(icon, color: const Color(0xFFFFD66B)),
              suffixIcon: suffix,
              filled: true,
              fillColor: const Color(0xFF382016),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE0B52F)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFFFC928), width: 2),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      );
}
