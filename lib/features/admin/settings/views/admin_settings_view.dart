import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/core/widgets/account_dialogs.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/auth/views/user_profile_view.dart';
import 'package:roomease/features/owner/settings/repositories/settings_repository.dart';

/// Màn hình Cài đặt tài khoản Quản trị viên (Hồ sơ, Avatar, Ngôn ngữ, Mật khẩu, Đăng xuất).
class AdminSettingsView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;
  final AuthViewModel? authViewModel;
  final SettingsRepository? settingsRepository;

  const AdminSettingsView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
    this.authViewModel,
    this.settingsRepository,
  });

  @override
  State<AdminSettingsView> createState() => _AdminSettingsViewState();
}

class _AdminSettingsViewState extends State<AdminSettingsView> {
  late final AuthViewModel _authViewModel;
  late final bool _ownsAuthViewModel;
  late final SettingsRepository _settingsRepository;
  late String _language;

  bool get _isVi => _language == 'vi';

  @override
  void initState() {
    super.initState();
    _language = widget.currentLanguage;
    _settingsRepository = widget.settingsRepository ?? SettingsRepository();
    if (widget.authViewModel != null) {
      _authViewModel = widget.authViewModel!;
      _ownsAuthViewModel = false;
    } else {
      _authViewModel = AuthViewModel()..loadCurrentUser();
      _ownsAuthViewModel = true;
    }
  }

  @override
  void didUpdateWidget(covariant AdminSettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _language = widget.currentLanguage;
    }
  }

  @override
  void dispose() {
    if (_ownsAuthViewModel) {
      _authViewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Cài đặt Quản trị viên' : 'Admin Settings',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AnimatedBuilder(
        animation: _authViewModel,
        builder: (context, _) {
          final user = _authViewModel.currentUser;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(_isVi ? 'Tài khoản quản trị' : 'Admin Account'),
                const SizedBox(height: 12),
                _buildProfileCard(
                  fullName: user?.fullName ?? '',
                  email: user?.email ?? '',
                  phone: user?.phone ?? '',
                  uid: user?.uid ?? '',
                  avatarUrl: user?.avatarUrl,
                  onOpenProfile: user == null
                      ? null
                      : () async {
                          final updated = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => UserProfileView(
                                currentLanguage: _language,
                                user: user,
                                viewModel: _authViewModel,
                              ),
                            ),
                          );
                          if (updated == true && mounted) {
                            await _authViewModel.loadCurrentUser();
                          }
                        },
                  onEditInfo: user == null
                      ? null
                      : () => _showEditProfileDialog(
                          currentName: user.fullName,
                          currentPhone: user.phone,
                        ),
                ),
                const SizedBox(height: 24),
                _sectionTitle(_isVi ? 'Tùy chỉnh' : 'Preferences'),
                const SizedBox(height: 12),
                _buildLanguageCard(),
                const SizedBox(height: 24),
                _sectionTitle(_isVi ? 'Bảo mật' : 'Security'),
                const SizedBox(height: 12),
                _buildSecurityCard(),
                const SizedBox(height: 24),
                _sectionTitle(_isVi ? 'Thông tin ứng dụng' : 'Application'),
                const SizedBox(height: 12),
                _buildAboutCard(),
                const SizedBox(height: 24),
                _buildLogoutButton(),
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'RoomEase Admin © 2026',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildProfileCard({
    required String fullName,
    required String email,
    required String phone,
    required String uid,
    required String? avatarUrl,
    required VoidCallback? onOpenProfile,
    required VoidCallback? onEditInfo,
  }) {
    final displayName = fullName.trim().isEmpty
        ? (_isVi ? 'Quản trị viên RoomEase' : 'RoomEase Admin')
        : fullName;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onOpenProfile,
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary,
                  backgroundImage:
                      avatarUrl != null && avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                  child: avatarUrl == null || avatarUrl.isEmpty
                      ? const Icon(
                          Icons.admin_panel_settings_outlined,
                          color: Colors.white,
                          size: 28,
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
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email.isEmpty ? '--' : email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        phone,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onEditInfo != null)
                IconButton(
                  tooltip: _isVi ? 'Chỉnh sửa thông tin' : 'Edit profile',
                  onPressed: onEditInfo,
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                ),
            ],
          ),
          if (uid.isNotEmpty) ...[
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'UID: $uid',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: uid));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _isVi ? 'Đã sao chép UID.' : 'UID copied.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: Text(_isVi ? 'Sao chép' : 'Copy'),
                ),
              ],
            ),
          ],
          if (onOpenProfile != null) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenProfile,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _isVi ? 'Đổi ảnh đại diện & xem hồ sơ' : 'Avatar & Profile',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLanguageCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          const Icon(Icons.language, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _isVi ? 'Ngôn ngữ hiển thị' : 'Display language',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _language,
              items: const [
                DropdownMenuItem(value: 'vi', child: Text('Tiếng Việt')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (value) {
                if (value == null || value == _language) return;
                setState(() => _language = value);
                widget.onChangeLanguage(value);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return _buildSurfaceCard(
      child: ListTile(
        leading: const Icon(Icons.lock_reset_outlined, color: AppColors.primary),
        title: Text(_isVi ? 'Đổi mật khẩu' : 'Change password'),
        subtitle: Text(
          _isVi
              ? 'Cập nhật mật khẩu tài khoản quản trị'
              : 'Update administrator password',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _showChangePasswordDialog,
      ),
    );
  }

  Widget _buildAboutCard() {
    return _buildSurfaceCard(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.verified_user_outlined, color: AppColors.primary),
            title: Text(_isVi ? 'Vai trò' : 'Role'),
            trailing: Text(
              _isVi ? 'Quản trị viên' : 'Administrator',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: Text(_isVi ? 'Phiên bản' : 'Version'),
            trailing: const Text(
              '1.0.0',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout, color: AppColors.overdue),
        label: Text(
          _isVi ? 'Đăng xuất' : 'Log out',
          style: const TextStyle(
            color: AppColors.overdue,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: const BorderSide(color: AppColors.overdue),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditProfileDialog({
    required String currentName,
    required String currentPhone,
  }) async {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isVi ? 'Cập nhật hồ sơ' : 'Update profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: _isVi ? 'Họ và tên' : 'Full name',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _isVi
                        ? 'Vui lòng nhập họ tên.'
                        : 'Please enter full name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _isVi ? 'Số điện thoại' : 'Phone',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isVi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(_isVi ? 'Lưu' : 'Save'),
          ),
        ],
      ),
    );

    final newName = nameController.text.trim();
    final newPhone = phoneController.text.trim();
    nameController.dispose();
    phoneController.dispose();

    if (saved != true || !mounted) return;

    final ok = await _authViewModel.updateProfile(
      fullName: newName,
      phone: newPhone,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (_isVi ? 'Đã cập nhật hồ sơ.' : 'Profile updated.')
              : (_authViewModel.errorMessage ??
                    (_isVi ? 'Cập nhật thất bại.' : 'Update failed.')),
        ),
        backgroundColor: ok ? AppColors.available : AppColors.overdue,
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangePasswordDialog(
        isVietnamese: _isVi,
        onSubmit: ({required currentPassword, required newPassword}) async {
          try {
            await _settingsRepository.changePassword(
              currentPassword: currentPassword,
              newPassword: newPassword,
            );
            return null;
          } catch (e) {
            return AppErrorMessage.format(e, isVietnamese: _isVi);
          }
        },
      ),
    );

    if (changed == true && mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isVi
                ? 'Đổi mật khẩu thành công!'
                : 'Password changed successfully!',
          ),
          backgroundColor: AppColors.available,
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isVi ? 'Đăng xuất' : 'Log out'),
        content: Text(
          _isVi
              ? 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Quản trị?'
              : 'Are you sure you want to log out of Admin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isVi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_isVi ? 'Đăng xuất' : 'Log out'),
          ),
        ],
      ),
    );
    if (shouldLogout != true || !mounted) return;
    try {
      await widget.onLogout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error, isVietnamese: _isVi)),
        ),
      );
    }
  }

  Widget _buildSurfaceCard({required Widget child}) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    );
  }
}
