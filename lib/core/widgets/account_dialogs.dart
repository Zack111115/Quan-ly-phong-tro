import 'package:material_ui/material_ui.dart';

/// Hộp thoại đổi mật khẩu dùng chung, tự giải phóng các controller khi đóng xong.
class ChangePasswordDialog extends StatefulWidget {
  final bool isVietnamese;
  final bool requireDifferentPassword;
  final Future<String?> Function({
    required String currentPassword,
    required String newPassword,
  })
  onSubmit;

  const ChangePasswordDialog({
    super.key,
    required this.isVietnamese,
    required this.onSubmit,
    this.requireDifferentPassword = true,
  });

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final TextEditingController _currentController = TextEditingController();
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  String? _validationError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vi = widget.isVietnamese;
    final currentPassword = _currentController.text.trim();
    final newPassword = _newController.text.trim();
    final confirmPassword = _confirmController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      setState(() {
        _validationError = vi
            ? 'Vui lòng nhập đầy đủ thông tin.'
            : 'Please fill in all fields.';
      });
      return;
    }

    if (newPassword.length < 6) {
      setState(() {
        _validationError = vi
            ? 'Mật khẩu mới phải có ít nhất 6 ký tự.'
            : 'New password must have at least 6 characters.';
      });
      return;
    }

    if (widget.requireDifferentPassword && newPassword == currentPassword) {
      setState(() {
        _validationError = vi
            ? 'Mật khẩu mới phải khác mật khẩu hiện tại.'
            : 'New password must differ from current password.';
      });
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() {
        _validationError = vi
            ? 'Xác nhận mật khẩu không khớp.'
            : 'Password confirmation does not match.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationError = null;
    });

    final errorMessage = await widget.onSubmit(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    if (!mounted) return;

    if (errorMessage == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSubmitting = false;
        _validationError = errorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vi = widget.isVietnamese;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: Text(vi ? 'Đổi mật khẩu' : 'Change password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _currentController,
                obscureText: true,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: vi ? 'Mật khẩu hiện tại' : 'Current password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _newController,
                obscureText: true,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: vi ? 'Mật khẩu mới' : 'New password',
                  prefixIcon: const Icon(Icons.lock_reset),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirmController,
                obscureText: true,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: vi
                      ? 'Xác nhận mật khẩu mới'
                      : 'Confirm new password',
                  prefixIcon: const Icon(Icons.verified_user_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _validationError!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => Navigator.pop(context, false),
            child: Text(vi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(vi ? 'Xác nhận' : 'Confirm'),
          ),
        ],
      ),
    );
  }
}

/// Hộp thoại xác nhận xóa tài khoản dùng chung, tự giải phóng controller khi đóng xong.
class DeleteAccountDialog extends StatefulWidget {
  final bool isVietnamese;
  final String description;
  final Future<String?> Function(String password) onSubmit;

  const DeleteAccountDialog({
    super.key,
    required this.isVietnamese,
    required this.description,
    required this.onSubmit,
  });

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final TextEditingController _passwordController = TextEditingController();

  String? _validationError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vi = widget.isVietnamese;
    final password = _passwordController.text;

    if (password.isEmpty) {
      setState(() {
        _validationError = vi
            ? 'Vui lòng nhập mật khẩu.'
            : 'Please enter your password.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationError = null;
    });

    final errorMessage = await widget.onSubmit(password);

    if (!mounted) return;

    if (errorMessage == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSubmitting = false;
        _validationError = errorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vi = widget.isVietnamese;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: Text(vi ? 'Xóa tài khoản' : 'Delete account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.description),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: vi ? 'Mật khẩu hiện tại' : 'Current password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) {
                  if (!_isSubmitting && _validationError != null) {
                    setState(() {
                      _validationError = null;
                    });
                  }
                },
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _validationError!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => Navigator.pop(context, false),
            child: Text(vi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(vi ? 'Xóa tài khoản' : 'Delete account'),
          ),
        ],
      ),
    );
  }
}
