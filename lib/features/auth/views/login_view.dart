import 'package:material_ui/material_ui.dart';

import '../viewmodels/auth_view_model.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final AuthViewModel? viewModel;

  const LoginView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    this.viewModel,
  });

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AuthViewModel _viewModel;
  late final bool _ownsViewModel;

  bool _obscurePassword = true;

  bool get isEnglish => widget.currentLanguage == 'en';

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _viewModel = AuthViewModel();
      _ownsViewModel = true;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await _viewModel.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEnglish ? 'Login successful!' : 'Đăng nhập thành công!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _viewModel.errorMessage ??
                (isEnglish ? 'Login failed.' : 'Đăng nhập thất bại.'),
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: DropdownButton<String>(
                      value: widget.currentLanguage,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                          value: 'vi',
                          child: Text('🇻🇳 Tiếng Việt'),
                        ),
                        DropdownMenuItem(
                          value: 'en',
                          child: Text('🇬🇧 English'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          widget.onChangeLanguage(value);
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 28),

                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'RoomEase',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isEnglish
                        ? 'Smart Room Rental Management'
                        : 'Quản lý phòng trọ thông minh',
                    style: const TextStyle(fontSize: 15, color: Colors.grey),
                  ),

                  const SizedBox(height: 36),

                  Text(
                    isEnglish ? 'Welcome back!' : 'Chào mừng trở lại!',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isEnglish
                        ? 'Sign in to continue using RoomEase.'
                        : 'Đăng nhập để tiếp tục sử dụng RoomEase.',
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 28),

                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          isEnglish ? 'Email' : 'Địa chỉ Email',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(height: 8),

                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'example@gmail.com',
                            prefixIcon: const Icon(Icons.email_outlined),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return isEnglish
                                  ? 'Please enter your email.'
                                  : 'Vui lòng nhập email.';
                            }

                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value.trim())) {
                              return isEnglish
                                  ? 'Invalid email address.'
                                  : 'Email không hợp lệ.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 20),

                        Text(
                          isEnglish ? 'Password' : 'Mật khẩu',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(height: 8),

                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            hintText: isEnglish
                                ? 'Enter your password'
                                : 'Nhập mật khẩu',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return isEnglish
                                  ? 'Please enter your password.'
                                  : 'Vui lòng nhập mật khẩu.';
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
                                onPressed: _viewModel.isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _viewModel.isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        isEnglish ? 'Sign in' : 'Đăng nhập',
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

                  const SizedBox(height: 24),

                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        isEnglish
                            ? "Don't have an account?"
                            : 'Chưa có tài khoản?',
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RegisterView(
                                currentLanguage: widget.currentLanguage,
                                onChangeLanguage: widget.onChangeLanguage,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          isEnglish ? 'Register' : 'Đăng ký ngay',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
