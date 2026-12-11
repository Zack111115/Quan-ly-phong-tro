import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/core/widgets/account_dialogs.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/auth/views/user_profile_view.dart';
import 'package:roomease/features/tenant/settings/models/tenant_profile_model.dart';
import 'package:roomease/features/tenant/settings/viewmodels/tenant_settings_view_model.dart';

class TenantSettingsView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;

  const TenantSettingsView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
  });

  @override
  State<TenantSettingsView> createState() => _TenantSettingsViewState();
}

class _TenantSettingsViewState extends State<TenantSettingsView> {
  late final TenantSettingsViewModel _viewModel;
  late final AuthViewModel _authViewModel;
  late final Stream<TenantProfileModel> _profileStream;
  late String _language;

  bool get _isVi => _language == 'vi';

  @override
  void initState() {
    super.initState();
    _language = widget.currentLanguage;
    _viewModel = TenantSettingsViewModel();
    _authViewModel = AuthViewModel()..loadCurrentUser();
    _profileStream = _viewModel.watchProfile();
  }

  @override
  void didUpdateWidget(covariant TenantSettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _language = widget.currentLanguage;
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _authViewModel.dispose();
    super.dispose();
  }

  Future<void> _copyUid(String uid) async {
    await Clipboard.setData(ClipboardData(text: uid));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isVi ? 'Đã sao chép Firebase UID.' : 'Firebase UID copied.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Hồ sơ & Cài đặt' : 'Profile & Settings',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<TenantProfileModel>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppErrorMessage.format(snapshot.error!, isVietnamese: _isVi),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final profile = snapshot.data;
          if (profile == null) {
            return Center(
              child: Text(
                _isVi ? 'Không có thông tin tài khoản.' : 'No account data.',
              ),
            );
          }

          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, _) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(_isVi ? 'Tài khoản' : 'Account'),
                    const SizedBox(height: 12),
                    _buildAccountCard(profile),
                    const SizedBox(height: 16),
                    _buildUidCard(profile.user.uid),
                    if (profile.linkedTenant != null) ...[
                      const SizedBox(height: 24),
                      _sectionTitle(
                        _isVi ? 'Hồ sơ người thuê' : 'Tenant record',
                      ),
                      const SizedBox(height: 12),
                      _buildLinkedTenantCard(profile),
                    ],
          const SizedBox(height: 24),
          _sectionTitle(_isVi ? 'Tùy chỉnh' : 'Preferences'),
                    const SizedBox(height: 12),
                    _buildLanguageCard(),
                    const SizedBox(height: 24),
                    _sectionTitle(_isVi ? 'Bảo mật' : 'Security'),
                    const SizedBox(height: 12),
                    _buildSecurityCard(),
                    const SizedBox(height: 24),
                    _sectionTitle(_isVi ? 'Ứng dụng' : 'Application'),
                    const SizedBox(height: 12),
                    _buildAboutCard(),
                    const SizedBox(height: 24),
                    _buildLogoutButton(),
                    const SizedBox(height: 12),
                    _buildDeleteAccountButton(),
                    const SizedBox(height: 28),
                    const Center(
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
              );
            },
          );
        },
      ),
    );
  }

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

  Widget _buildAccountCard(TenantProfileModel profile) {
    final user = profile.user;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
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
                setState(() {});
              }
            },
            child: CircleAvatar(
              radius: 27,
              backgroundColor: AppColors.primary,
              backgroundImage:
                  user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                      ? NetworkImage(user.avatarUrl!)
                      : null,
              child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                  ? Text(
                      user.fullName.isEmpty
                          ? '?'
                          : user.fullName.trim()[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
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
                  user.fullName.isEmpty
                      ? (_isVi ? 'Người thuê RoomEase' : 'RoomEase Tenant')
                      : user.fullName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (user.phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.phone,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _isVi ? 'Tài khoản Người thuê' : 'Tenant account',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: _isVi ? 'Chỉnh sửa' : 'Edit',
            onPressed: () => _showEditProfileDialog(profile),
            icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildUidCard(String uid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isVi ? 'Mã tài khoản (Firebase UID)' : 'Firebase UID',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _copyUid(uid),
                icon: const Icon(Icons.copy, size: 16),
                label: Text(_isVi ? 'Sao chép' : 'Copy'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            uid,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _isVi
                ? 'Gửi mã này cho chủ trọ để liên kết tài khoản với hồ sơ phòng trọ của bạn.'
                : 'Share this UID with your landlord to link your account to your room profile.',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedTenantCard(TenantProfileModel profile) {
    final tenant = profile.linkedTenant!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _infoRow(_isVi ? 'Họ tên hồ sơ' : 'Profile name', tenant.fullName),
          _infoRow(_isVi ? 'Số điện thoại' : 'Phone', tenant.phone),
          if (profile.propertyName.isNotEmpty)
            _infoRow(_isVi ? 'Nhà trọ' : 'Property', profile.propertyName),
          if (profile.roomName.isNotEmpty)
            _infoRow(_isVi ? 'Phòng' : 'Room', profile.roomName),
          if (tenant.identityNumber.isNotEmpty)
            _infoRow(_isVi ? 'Số CCCD' : 'ID number', tenant.identityNumber),
          if (tenant.address.isNotEmpty)
            _infoRow(_isVi ? 'Địa chỉ' : 'Address', tenant.address),
          if (tenant.emergencyContact.isNotEmpty)
            _infoRow(
              _isVi ? 'Liên hệ khẩn cấp' : 'Emergency contact',
              '${tenant.emergencyContact} ${tenant.emergencyPhone}'.trim(),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
                  _isVi ? 'Ngôn ngữ' : 'Language',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isVi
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
            value: _language,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'vi', child: Text('Tiếng Việt')),
              DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _language = value);
              widget.onChangeLanguage(value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
      decoration: _cardDecoration(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: const Icon(Icons.lock_outline, color: AppColors.primary),
        title: Text(
          _isVi ? 'Đổi mật khẩu' : 'Change password',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          _isVi ? 'Cập nhật mật khẩu đăng nhập' : 'Update your login password',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _showChangePasswordDialog,
      ),
    );
  }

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
              _isVi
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
              _isVi ? 'Phiên bản' : 'Version',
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
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: const BorderSide(color: AppColors.overdue),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteAccountButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _viewModel.isDeletingAccount
            ? null
            : _showDeleteAccountDialog,
        icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
        label: Text(
          _isVi ? 'Xóa tài khoản' : 'Delete account',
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

  Future<void> _showEditProfileDialog(TenantProfileModel profile) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditProfileDialog(
        profile: profile,
        isVi: _isVi,
        viewModel: _viewModel,
      ),
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi ? 'Đã cập nhật thông tin tài khoản.' : 'Profile updated.',
          ),
        ),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangePasswordDialog(
        isVietnamese: _isVi,
        requireDifferentPassword: false,
        onSubmit: ({required currentPassword, required newPassword}) async {
          final ok = await _viewModel.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
          if (ok) return null;
          return _viewModel.errorMessage ??
              (_isVi ? 'Không thể đổi mật khẩu.' : 'Unable to change password.');
        },
      ),
    );

    if (success == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi
                ? 'Đổi mật khẩu thành công.'
                : 'Password changed successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isVi ? 'Đăng xuất' : 'Log out'),
        content: Text(
          _isVi
              ? 'Bạn có chắc chắn muốn đăng xuất khỏi RoomEase không?'
              : 'Are you sure you want to log out of RoomEase?',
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

    if (confirmed != true || !mounted) return;
    await widget.onLogout();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _showDeleteAccountDialog() async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(
        isVietnamese: _isVi,
        description: _isVi
            ? 'Thao tác này sẽ xóa vĩnh viễn tài khoản đăng nhập của bạn.'
            : 'This permanently deletes your login account.',
        onSubmit: (password) async {
          final ok = await _viewModel.deleteAccount(password: password);
          if (ok) return null;
          return _viewModel.errorMessage ??
              (_isVi ? 'Không thể xóa tài khoản.' : 'Unable to delete account.');
        },
      ),
    );

    if (deleted == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    );
  }
}

/// Hộp thoại cập nhật hồ sơ người thuê, tự giải phóng controller khi đóng xong.
class _EditProfileDialog extends StatefulWidget {
  final TenantProfileModel profile;
  final bool isVi;
  final TenantSettingsViewModel viewModel;

  const _EditProfileDialog({
    required this.profile,
    required this.isVi,
    required this.viewModel,
  });

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _error;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.profile.user.fullName,
    );
    _phoneController = TextEditingController(text: widget.profile.user.phone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _error = widget.isVi
            ? 'Vui lòng nhập họ tên.'
            : 'Please enter your name.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final ok = await widget.viewModel.updateProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSubmitting = false;
        _error = widget.viewModel.errorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vi = widget.isVi;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: Text(vi ? 'Cập nhật thông tin' : 'Update profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: vi ? 'Họ và tên' : 'Full name',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: vi ? 'Số điện thoại' : 'Phone',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Colors.red)),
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
            child: Text(vi ? 'Lưu' : 'Save'),
          ),
        ],
      ),
    );
  }
}


