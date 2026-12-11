import 'package:material_ui/material_ui.dart';

import '../viewmodels/auth_view_model.dart';

class RegisterView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;

  const RegisterView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
  });

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AuthViewModel _viewModel;

  String _role = 'owner';

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool get isEnglish => widget.currentLanguage == 'en';

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await _viewModel.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      phone: _phoneController.text.trim(),
      role: _role,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEnglish
                ? 'Account created successfully!'
                : 'Đăng ký tài khoản thành công!',
          ),
        ),
      );

      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _viewModel.errorMessage ??
                (isEnglish ? 'Registration failed.' : 'Đăng ký thất bại.'),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF173F35);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        elevation: 0,
        title: Text(
          isEnglish ? 'Create account' : 'Tạo tài khoản',
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
        iconTheme: IconThemeData(color: primaryColor),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEnglish ? 'Join RoomEase' : 'Tham gia RoomEase',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      isEnglish ? 'Create an account to manage your rental.' : 'Tạo tài khoản để sử dụng hệ thống quản lý phòng trọ.',
                      style: const TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 28),

                    _buildLabel(isEnglish ? 'Full name' : 'Họ và tên'),

                    TextFormField(
                      controller: _nameController,
                      decoration: _decoration(
                        isEnglish ? 'Enter your full name' : 'Nhập họ và tên',
                        Icons.person_outline,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return isEnglish
                              ? 'Please enter your name.'
                              : 'Vui lòng nhập họ tên.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildLabel(isEnglish ? 'Email' : 'Email'),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _decoration(
                        'example@gmail.com',
                        Icons.email_outlined,
                      ),
                      validator: (value) {
                        if (value == null ||
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value.trim())) {
                          return isEnglish
                              ? 'Invalid email address.'
                              : 'Email không hợp lệ.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildLabel(isEnglish ? 'Phone number' : 'Số điện thoại'),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _decoration(
                        isEnglish ? 'Enter phone number' : 'Nhập số điện thoại',
                        Icons.phone_outlined,
                      ),
                    ),

                    const SizedBox(height: 18),

                    _buildLabel(isEnglish ? 'Account type' : 'Loại tài khoản'),

                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      decoration: _decoration('', Icons.badge_outlined),
                      items: [
                        DropdownMenuItem(
                          value: 'owner',
                          child: Text(isEnglish ? 'Property owner' : 'Chủ trọ'),
                        ),
                        DropdownMenuItem(
                          value: 'tenant',
                          child: Text(isEnglish ? 'Tenant' : 'Người thuê'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _role = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildLabel(isEnglish ? 'Password' : 'Mật khẩu'),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration:
                          _decoration(
                            isEnglish
                                ? 'At least 6 characters'
                                : 'Ít nhất 6 ký tự',
                            Icons.lock_outline,
                          ).copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return isEnglish
                              ? 'Password must have at least 6 characters.'
                              : 'Mật khẩu phải có ít nhất 6 ký tự.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildLabel(
                      isEnglish ? 'Confirm password' : 'Xác nhận mật khẩu',
                    ),

                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      decoration:
                          _decoration(
                            isEnglish
                                ? 'Re-enter password'
                                : 'Nhập lại mật khẩu',
                            Icons.lock_outline,
                          ).copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                });
                              },
                            ),
                          ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return isEnglish
                              ? 'Passwords do not match.'
                              : 'Mật khẩu xác nhận không khớp.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

                    AnimatedBuilder(
                      animation: _viewModel,
                      builder: (context, child) {
                        return SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _viewModel.isLoading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _viewModel.isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    isEnglish
                                        ? 'Create account'
                                        : 'Đăng ký tài khoản',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        );
                      },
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

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  InputDecoration _decoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
