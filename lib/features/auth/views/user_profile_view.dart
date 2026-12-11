import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/services/cloudinary_service.dart';
import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/auth/models/user_model.dart';

class UserProfileView extends StatefulWidget {
  final String currentLanguage;
  final UserModel user;
  final AuthViewModel viewModel;

  const UserProfileView({
    super.key,
    required this.currentLanguage,
    required this.user,
    required this.viewModel,
  });

  @override
  State<UserProfileView> createState() => _UserProfileViewState();
}

class _UserProfileViewState extends State<UserProfileView> {
  late final TextEditingController _avatarController;
  bool _isUpdating = false;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _avatarController = TextEditingController(text: widget.user.avatarUrl ?? '');
  }

  @override
  void dispose() {
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _updateAvatar() async {
    final newUrl = _avatarController.text.trim();
    if (newUrl.isNotEmpty &&
        !RegExp(r'^https?://').hasMatch(newUrl)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi ? 'URL ảnh không hợp lệ.' : 'Invalid image URL.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isUpdating = true;
    });

    final ok = await widget.viewModel.updateProfile(
      avatarUrl: newUrl.isEmpty ? null : newUrl,
      clearAvatarUrl: newUrl.isEmpty,
    );

    if (!mounted) return;
    setState(() {
      _isUpdating = false;
    });

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi ? 'Đã cập nhật avatar.' : 'Avatar updated.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.errorMessage ??
                (_isVi
                    ? 'Không thể cập nhật avatar.'
                    : 'Could not update avatar.'),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Chọn ảnh từ thiết bị, tải lên Cloudinary và lưu avatarUrl.
  Future<void> _pickAndUploadAvatar() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );

    if (result == null || result.files.isEmpty || !mounted) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi ? 'Không thể đọc file ảnh.' : 'Could not read image file.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (bytes.lengthInBytes > 10 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi
                ? 'Mỗi ảnh phải nhỏ hơn 10 MB.'
                : 'Each image must be smaller than 10 MB.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isUpdating = true;
    });

    try {
      final imageUrl = await CloudinaryService.uploadRoomImage(
        bytes: bytes,
        fileName: file.name,
      );

      final ok = await widget.viewModel.updateProfile(
        avatarUrl: imageUrl,
      );

      if (!mounted) return;
      setState(() {
        _isUpdating = false;
      });

      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isVi ? 'Đã cập nhật avatar.' : 'Avatar updated.',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.viewModel.errorMessage ??
                  (_isVi
                      ? 'Không thể cập nhật avatar.'
                      : 'Could not update avatar.'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_cleanError(error)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _cleanError(Object error) {
    return AppErrorMessage.format(error, isVietnamese: _isVi);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Thông tin cá nhân' : 'Profile',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 55,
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
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                if (!_isUpdating)
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _pickAndUploadAvatar,
                      tooltip: _isVi ? 'Chọn ảnh từ thiết bị' : 'Pick from device',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              user.fullName.isEmpty
                  ? (_isVi ? 'Không có tên' : 'No name')
                  : user.fullName,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              user.email,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (user.phone.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                user.phone,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            _buildInfoRow(
              _isVi ? 'Vai trò' : 'Role',
              user.role.toUpperCase(),
              Icons.badge_outlined,
            ),
            _buildInfoRow(
              _isVi ? 'Trạng thái' : 'Status',
              user.status.toUpperCase(),
              user.isActive ? Icons.check_circle : Icons.error_outline,
              user.isActive ? Colors.green : Colors.red,
            ),
            _buildInfoRow(
              _isVi ? 'UID' : 'UID',
              user.uid,
              Icons.vpn_key,
              AppColors.textSecondary,
            ),
            const SizedBox(height: 32),
            _buildAvatarUrlSection(),
            const SizedBox(height: 32),
            if (!_isUpdating)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: Text(_isVi ? 'Đóng' : 'Close'),
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon,
      [Color? iconColor]) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? AppColors.primary, size: 22),
          const SizedBox(width: 16),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarUrlSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isVi ? 'URL ảnh đại diện' : 'Avatar image URL',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _avatarController,
          enabled: !_isUpdating,
          decoration: InputDecoration(
            hintText: _isVi
                ? 'Nhập link ảnh (https://...)'
                : 'Enter image link (https://...)',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.link_outlined),
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isUpdating ? null : _pickAndUploadAvatar,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _isVi ? 'Chọn ảnh từ thiết bị' : 'Pick from device',
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isUpdating ? null : _updateAvatar,
            icon: _isUpdating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _isUpdating
                  ? (_isVi ? 'Đang cập nhật...' : 'Updating...')
                  : (_isVi ? 'Cập nhật avatar' : 'Update avatar'),
            ),
          ),
        ),
      ],
    );
  }
}
