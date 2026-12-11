import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/widgets/account_dialogs.dart';

import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/auth/views/user_profile_view.dart';

import 'package:roomease/features/owner/settings/viewmodels/settings_view_model.dart';

class SettingsView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;

  const SettingsView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final SettingsViewModel _viewModel;
  late final AuthViewModel _authViewModel;

  bool get _isVietnamese => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = SettingsViewModel();
    _authViewModel = AuthViewModel();
    _authViewModel.loadCurrentUser();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _authViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_viewModel, _authViewModel]),
      builder: (context, child) {
        final account = _viewModel.account;
        final profile = _authViewModel.currentUser;
        final resolvedName =
            (profile != null && profile.fullName.trim().isNotEmpty)
            ? profile.fullName
            : (account?.displayName ?? (_isVietnamese ? 'Chủ trọ' : 'Owner'));

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              _isVietnamese ? 'Cài đặt' : 'Settings',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            backgroundColor: AppColors.surface,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(_isVietnamese ? 'Tài khoản' : 'Account'),

                const SizedBox(height: 14),

                _buildAccountCard(
                  displayName: resolvedName,
                  email:
                      account?.email ??
                      (_isVietnamese ? 'Chưa có thông tin' : 'Unavailable'),
                ),

                const SizedBox(height: 24),

                _sectionTitle(_isVietnamese ? 'Tùy chỉnh' : 'Preferences'),

                const SizedBox(height: 14),

                _buildLanguageCard(),

                const SizedBox(height: 24),

                _sectionTitle(_isVietnamese ? 'Bảo mật' : 'Security'),

                const SizedBox(height: 14),

                _buildSecurityCard(),

                const SizedBox(height: 24),

                _sectionTitle(_isVietnamese ? 'Ứng dụng' : 'Application'),

                const SizedBox(height: 14),

                _buildAboutCard(),

                const SizedBox(height: 24),

                _buildLogoutButton(),

                const SizedBox(height: 12),

                _buildDeleteAccountButton(),

                const SizedBox(height: 30),

                Center(
                  child: Text(
                    'RoomEase © 2026',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // SECTION TITLE
  // =====================================================

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  // =====================================================
  // ACCOUNT
  // =====================================================

  Widget _buildAccountCard({
    required String displayName,
    required String email,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Row(
          children: [
            GestureDetector(
              onTap: () async {
                final user = _authViewModel.currentUser;
                if (user == null) return;
                final updated = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UserProfileView(
                      currentLanguage: widget.currentLanguage,
                      user: user,
                      viewModel: _authViewModel,
                    ),
                  ),
                );
                if (updated == true && mounted) {
                  _viewModel.loadAccount();
                  await _authViewModel.loadCurrentUser();
                }
              },
              child: CircleAvatar(
                radius: 27,
                backgroundColor: AppColors.primary,
                backgroundImage:
                    _authViewModel.currentUser?.avatarUrl != null &&
                            _authViewModel.currentUser!.avatarUrl!.isNotEmpty
                        ? NetworkImage(
                            _authViewModel.currentUser!.avatarUrl!,
                          )
                        : null,
                child:
                    _authViewModel.currentUser?.avatarUrl == null ||
                            _authViewModel.currentUser!.avatarUrl!.isEmpty
                        ? const Icon(
                            Icons.person_outline,
                            color: Colors.white,
                            size: 29,
                          )
                        : null,
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _isVietnamese ? 'Tài khoản Chủ trọ' : 'Owner account',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LANGUAGE
  // =====================================================

  Widget _buildLanguageCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          const Icon(Icons.language, color: AppColors.primary, size: 23),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isVietnamese ? 'Ngôn ngữ' : 'Language',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isVietnamese
                      ? 'Chọn ngôn ngữ ứng dụng'
                      : 'Choose application language',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          DropdownButton<String>(
            value: widget.currentLanguage,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'vi', child: Text('Tiếng Việt')),
              DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (value) {
              if (value == null) return;
              widget.onChangeLanguage(value);
            },
          ),
        ],
      ),
    );
  }

  // =====================================================
  // SECURITY
  // =====================================================

  Widget _buildSecurityCard() {
    return Container(
      decoration: _cardDecoration(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: const Icon(Icons.lock_outline, color: AppColors.primary),
        title: Text(
          _isVietnamese ? 'Đổi mật khẩu' : 'Change password',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          _isVietnamese
              ? 'Cập nhật mật khẩu đăng nhập'
              : 'Update your login password',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _showChangePasswordDialog,
      ),
    );
  }

  // =====================================================
  // CHANGE PASSWORD DIALOG
  // =====================================================

  Future<void> _showChangePasswordDialog() async {
    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangePasswordDialog(
        isVietnamese: _isVietnamese,
        onSubmit: ({required currentPassword, required newPassword}) async {
          final result = await _viewModel.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
          if (result) return null;
          return _viewModel.errorMessage ??
              (_isVietnamese
                  ? 'Không thể đổi mật khẩu.'
                  : 'Unable to change password.');
        },
      ),
    );

    if (!mounted) return;

    if (success == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVietnamese
                ? 'Đổi mật khẩu thành công.'
                : 'Password changed successfully.',
          ),
        ),
      );
    }
  }

  // =====================================================
  // ABOUT APPLICATION
  // =====================================================

  Widget _buildAboutCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.home_work_outlined,
              color: AppColors.primary,
            ),
            title: const Text(
              'RoomEase',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Text(
              _isVietnamese
                  ? 'Ứng dụng quản lý nhà trọ'
                  : 'Rental management application',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: Text(
              _isVietnamese ? 'Phiên bản' : 'Version',
              style: const TextStyle(color: AppColors.textPrimary),
            ),
            trailing: const Text(
              '1.0.0',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LOGOUT
  // =====================================================

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout, color: AppColors.overdue),
        label: Text(
          _isVietnamese ? 'Đăng xuất' : 'Log out',
          style: const TextStyle(
            color: AppColors.overdue,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: const BorderSide(color: AppColors.overdue),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(_isVietnamese ? 'Đăng xuất' : 'Log out'),
          content: Text(
            _isVietnamese
                ? 'Bạn có chắc chắn muốn đăng xuất khỏi RoomEase không?'
                : 'Are you sure you want to log out of RoomEase?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(_isVietnamese ? 'Hủy' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(_isVietnamese ? 'Đăng xuất' : 'Log out'),
            ),
          ],
        );
      },
    );

    if (!mounted || result != true) return;

    try {
      await widget.onLogout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVietnamese
                ? 'Đăng xuất thất bại: $error'
                : 'Log out failed: $error',
          ),
        ),
      );
    }
  }

  // =====================================================
  // DELETE ACCOUNT
  // =====================================================

  Widget _buildDeleteAccountButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _viewModel.isDeletingAccount
            ? null
            : _showDeleteAccountDialog,
        icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
        label: Text(
          _isVietnamese ? 'Xóa tài khoản' : 'Delete account',
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: const BorderSide(color: Colors.red),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteAccountDialog() async {
    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(
        isVietnamese: _isVietnamese,
        description: _isVietnamese
            ? 'Thao tác này sẽ xóa vĩnh viễn tài khoản và dữ liệu quản lý của bạn.'
            : 'This permanently deletes your account and management data.',
        onSubmit: (password) async {
          final result = await _viewModel.deleteAccount(password: password);
          if (result) return null;
          return _viewModel.errorMessage ??
              (_isVietnamese
                  ? 'Không thể xóa tài khoản.'
                  : 'Unable to delete account.');
        },
      ),
    );

    if (!mounted) return;

    if (success == true) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // =====================================================
  // COMMON DECORATION
  // =====================================================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    );
  }
}
