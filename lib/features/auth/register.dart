import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nutribytev01/supabase/auth_controller.dart';
import 'login.dart';

// Country model for phone prefix selection
class _Country {
  final String name;
  final String flag;
  final String dialCode;
  final int digitCount; // expected local number digit count

  const _Country({
    required this.name,
    required this.flag,
    required this.dialCode,
    required this.digitCount,
  });
}

// Common countries list
const List<_Country> _countries = [
  _Country(name: 'Tunisia', flag: '🇹🇳', dialCode: '+216', digitCount: 8),
  _Country(name: 'Algeria', flag: '🇩🇿', dialCode: '+213', digitCount: 9),
  _Country(name: 'Morocco', flag: '🇲🇦', dialCode: '+212', digitCount: 9),
  _Country(name: 'Egypt', flag: '🇪🇬', dialCode: '+20', digitCount: 10),
  _Country(name: 'Libya', flag: '🇱🇾', dialCode: '+218', digitCount: 9),
  _Country(name: 'France', flag: '🇫🇷', dialCode: '+33', digitCount: 9),
  _Country(name: 'Germany', flag: '🇩🇪', dialCode: '+49', digitCount: 10),
  _Country(name: 'United Kingdom', flag: '🇬🇧', dialCode: '+44', digitCount: 10),
  _Country(name: 'United States', flag: '🇺🇸', dialCode: '+1', digitCount: 10),
  _Country(name: 'Canada', flag: '🇨🇦', dialCode: '+1', digitCount: 10),
  _Country(name: 'Saudi Arabia', flag: '🇸🇦', dialCode: '+966', digitCount: 9),
  _Country(name: 'UAE', flag: '🇦🇪', dialCode: '+971', digitCount: 9),
  _Country(name: 'Qatar', flag: '🇶🇦', dialCode: '+974', digitCount: 8),
  _Country(name: 'Kuwait', flag: '🇰🇼', dialCode: '+965', digitCount: 8),
  _Country(name: 'Jordan', flag: '🇯🇴', dialCode: '+962', digitCount: 9),
  _Country(name: 'Lebanon', flag: '🇱🇧', dialCode: '+961', digitCount: 8),
  _Country(name: 'Turkey', flag: '🇹🇷', dialCode: '+90', digitCount: 10),
  _Country(name: 'Italy', flag: '🇮🇹', dialCode: '+39', digitCount: 10),
  _Country(name: 'Spain', flag: '🇪🇸', dialCode: '+34', digitCount: 9),
  _Country(name: 'Netherlands', flag: '🇳🇱', dialCode: '+31', digitCount: 9),
  _Country(name: 'Belgium', flag: '🇧🇪', dialCode: '+32', digitCount: 9),
  _Country(name: 'Switzerland', flag: '🇨🇭', dialCode: '+41', digitCount: 9),
  _Country(name: 'Sweden', flag: '🇸🇪', dialCode: '+46', digitCount: 9),
  _Country(name: 'Australia', flag: '🇦🇺', dialCode: '+61', digitCount: 9),
  _Country(name: 'India', flag: '🇮🇳', dialCode: '+91', digitCount: 10),
  _Country(name: 'Brazil', flag: '🇧🇷', dialCode: '+55', digitCount: 11),
];

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController(); // local digits only
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  _Country _selectedCountry = _countries.first; // default: Tunisia

  final AuthController _authController = AuthController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Opens a bottom sheet to pick a country
  void _showCountryPicker() {
    final TextEditingController searchController = TextEditingController();
    List<_Country> filtered = List.from(_countries);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModalState) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: searchController,
                    autofocus: true,
                    style: const TextStyle(fontSize: 15, color: Color(0xFF2D3436)),
                    decoration: InputDecoration(
                      hintText: 'Search country...',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                      prefixIcon: Icon(Icons.search, color: Colors.grey.shade400),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onChanged: (q) {
                      setModalState(() {
                        filtered = _countries
                            .where((c) =>
                        c.name.toLowerCase().contains(q.toLowerCase()) ||
                            c.dialCode.contains(q))
                            .toList();
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final country = filtered[i];
                      final isSelected = country.dialCode == _selectedCountry.dialCode &&
                          country.name == _selectedCountry.name;
                      return ListTile(
                        leading: Text(country.flag, style: const TextStyle(fontSize: 26)),
                        title: Text(
                          country.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w300,
                            color: const Color(0xFF2D3436),
                          ),
                        ),
                        trailing: Text(
                          country.dialCode,
                          style: TextStyle(
                            fontSize: 14,
                            color: isSelected ? const Color(0xFF00bf63) : Colors.grey.shade500,
                            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w300,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            _selectedCountry = country;
                            _phoneController.clear();
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  // Phone field with country selector prefix
  Widget _buildPhoneField() {
    return FormField<String>(
      validator: (_) {
        final digits = _phoneController.text.trim();
        if (digits.isEmpty) return 'Please enter your phone number';
        if (!RegExp(r'^\d+$').hasMatch(digits)) return 'Only digits are allowed';
        if (digits.length != _selectedCountry.digitCount) {
          return 'Enter exactly ${_selectedCountry.digitCount} digits for ${_selectedCountry.name}';
        }
        return null;
      },
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Country selector button
                GestureDetector(
                  onTap: _showCountryPicker,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: state.hasError
                              ? Colors.red.shade300
                              : Colors.grey.shade300,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(_selectedCountry.flag, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 6),
                        Text(
                          _selectedCountry.dialCode,
                          style: const TextStyle(
                            fontSize: 15,
                            color: Color(0xFF2D3436),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_drop_down, color: Colors.grey.shade400, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Phone number input
                Expanded(
                  child: TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontSize: 16, color: Color(0xFF2D3436)),
                    onChanged: (_) => state.didChange(_phoneController.text),
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      labelStyle: TextStyle(
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w300,
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: state.hasError ? Colors.red.shade300 : Colors.grey.shade300,
                          width: 1,
                        ),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFF00bf63), width: 2),
                      ),
                      errorBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.red.shade300, width: 1),
                      ),
                      focusedErrorBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
                      ),
                      // No error here - shown below manually
                      errorStyle: const TextStyle(height: 0, fontSize: 0),
                    ),
                  ),
                ),
              ],
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 2),
                child: Text(
                  state.errorText!,
                  style: TextStyle(color: Colors.red.shade400, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  void _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Passwords do not match!'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Combine dial code + local digits for storage
    final fullPhone = '${_selectedCountry.dialCode}${_phoneController.text.trim()}';

    try {
      await _authController.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _nameController.text,
        phone: fullPhone,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Registration successful!'),
          backgroundColor: const Color(0xFF00bf63),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData prefixIcon,
    bool obscureText = false,
    bool? showVisibilityToggle,
    VoidCallback? onVisibilityToggle,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(fontSize: 16, color: Color(0xFF2D3436)),
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: TextStyle(
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w300,
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF00bf63), width: 2),
        ),
        errorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.red.shade300, width: 1),
        ),
        focusedErrorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.red.shade400, width: 2),
        ),
        prefixIcon: Icon(prefixIcon, color: Colors.grey.shade400, size: 22),
        suffixIcon: showVisibilityToggle == true
            ? IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.grey.shade400,
            size: 22,
          ),
          onPressed: onVisibilityToggle,
        )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    const SizedBox(height: 30),
                    const Text(
                      'Create Account',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w300,
                        color: Color(0xFF2D3436),
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Join us for a healthier lifestyle',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 50),
                    // Name field
                    _buildTextField(
                      controller: _nameController,
                      labelText: 'Full Name',
                      prefixIcon: Icons.person_outline,
                      validator: (value) =>
                      value == null || value.isEmpty ? 'Please enter your name' : null,
                    ),
                    const SizedBox(height: 25),
                    // Email field
                    _buildTextField(
                      controller: _emailController,
                      labelText: 'Email',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please enter your email';
                        if (!value.contains('@')) return 'Please enter a valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 25),
                    // Phone field with country picker
                    _buildPhoneField(),
                    const SizedBox(height: 25),
                    // Password field
                    _buildTextField(
                      controller: _passwordController,
                      labelText: 'Password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: !_isPasswordVisible,
                      showVisibilityToggle: true,
                      onVisibilityToggle: () =>
                          setState(() => _isPasswordVisible = !_isPasswordVisible),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please enter password';
                        if (value.length < 6) return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 25),
                    // Confirm Password field
                    _buildTextField(
                      controller: _confirmPasswordController,
                      labelText: 'Confirm Password',
                      prefixIcon: Icons.lock_outline,
                      obscureText: !_isConfirmPasswordVisible,
                      showVisibilityToggle: true,
                      onVisibilityToggle: () => setState(
                            () => _isConfirmPasswordVisible = !_isConfirmPasswordVisible,
                      ),
                      validator: (value) =>
                      value == null || value.isEmpty ? 'Please confirm your password' : null,
                    ),
                    const SizedBox(height: 40),
                    // Register button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00bf63),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                            : const Text(
                          'Create Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    // Sign in section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Already have an account?",
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              PageRouteBuilder(
                                pageBuilder: (context, animation, secondaryAnimation) =>
                                const LoginScreen(),
                                transitionsBuilder:
                                    (context, animation, secondaryAnimation, child) {
                                  return FadeTransition(opacity: animation, child: child);
                                },
                              ),
                            );
                          },
                          child: const Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF00bf63),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}