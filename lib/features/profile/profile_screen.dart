// lib/features/profile/profile_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/loading_widget.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passFormKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _userCtrl;
  final _currPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confPassCtrl = TextEditingController();

  Uint8List? _previewBytes;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _userCtrl = TextEditingController(text: user?.username ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _currPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 60);
    
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _previewBytes = bytes;
        _isActionLoading = true;
      });
      
      final ok = await context.read<AuthProvider>().updatePhoto(
        imageFile: kIsWeb ? null : File(picked.path),
        imageBytes: bytes,
        imageFilename: picked.name,
      );
      
      if (mounted) {
        setState(() => _isActionLoading = false);
        if (ok) {
          showAppSnackBar(context, message: 'Foto berhasil diunggah', type: SnackBarType.success);
          // Biarkan preview bytes bertahan sampai CachedNetworkImage berhasil memuat gambar dari URL baru
        } else {
          showAppSnackBar(context, message: context.read<AuthProvider>().errorMessage, type: SnackBarType.error);
          setState(() => _previewBytes = null);
        }
      }
    }
  }

  Future<void> _updateProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    setState(() => _isActionLoading = true);
    final ok = await context.read<AuthProvider>().updateProfile(name: _nameCtrl.text.trim(), username: _userCtrl.text.trim());
    if (mounted) {
      setState(() => _isActionLoading = false);
      showAppSnackBar(context, message: ok ? 'Profil diperbarui' : context.read<AuthProvider>().errorMessage, type: ok ? SnackBarType.success : SnackBarType.error);
    }
  }

  Future<void> _updatePassword() async {
    if (!_passFormKey.currentState!.validate()) return;
    if (_newPassCtrl.text != _confPassCtrl.text) {
      showAppSnackBar(context, message: 'Konfirmasi password tidak cocok', type: SnackBarType.error);
      return;
    }
    setState(() => _isActionLoading = true);
    final ok = await context.read<AuthProvider>().updatePassword(currentPassword: _currPassCtrl.text.trim(), newPassword: _newPassCtrl.text.trim());
    if (mounted) {
      setState(() => _isActionLoading = false);
      showAppSnackBar(context, message: ok ? 'Kata sandi diperbarui' : context.read<AuthProvider>().errorMessage, type: ok ? SnackBarType.success : SnackBarType.error);
      if (ok) {
        _currPassCtrl.clear();
        _newPassCtrl.clear();
        _confPassCtrl.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final colorScheme = Theme.of(context).colorScheme;

    if (auth.status == AuthStatus.loading && user == null) return const Scaffold(body: LoadingWidget());

    // FIXED: Only add version query param if URL is NOT signed (contains 'rahel.fun' or other static origins)
    // Adding query params to Signed URLs (AWS/Google) often invalidates the signature.
    String? photoUrl = user?.urlPhoto;
    if (photoUrl != null && !photoUrl.contains('?')) {
      photoUrl = '$photoUrl?v=${auth.photoVersion}';
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(title: const Text('Profil Saya')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.primary.withOpacity(0.3), width: 5),
                    ),
                    child: ClipOval(
                      child: _previewBytes != null 
                        ? Image.memory(_previewBytes!, fit: BoxFit.cover)
                        : (photoUrl != null 
                            ? CachedNetworkImage(
                                imageUrl: photoUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                errorWidget: (context, url, error) => _buildDefaultAvatar(colorScheme),
                              )
                            : _buildDefaultAvatar(colorScheme)),
                    ),
                  ),
                  if (_isActionLoading)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), shape: BoxShape.circle),
                        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Material(
                      elevation: 4,
                      shape: const CircleBorder(),
                      color: colorScheme.primary,
                      child: InkWell(
                        onTap: _isActionLoading ? null : _pickImage,
                        customBorder: const CircleBorder(),
                        child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.camera_alt_rounded, size: 24, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(user?.name ?? 'Pengguna', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF880E4F))),
            Text('@${user?.username ?? 'username'}', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
            const SizedBox(height: 32),

            _buildFormSection(context, 'Edit Profile', _profileFormKey, [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.person_rounded)),
                validator: (v) => v!.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _userCtrl,
                decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded)),
                validator: (v) => v!.isEmpty ? 'Username is required' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _isActionLoading ? null : _updateProfile, child: const Text('Save Changes')),
            ]),
            const SizedBox(height: 24),
            _buildFormSection(context, 'Security', _passFormKey, [
              TextFormField(
                controller: _currPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current Password', prefixIcon: Icon(Icons.lock_rounded)),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password', prefixIcon: Icon(Icons.key_rounded)),
                validator: (v) => v!.length < 6 ? 'Min 6 chars' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm Password', prefixIcon: Icon(Icons.check_circle_rounded)),
                validator: (v) => v != _newPassCtrl.text ? 'Doesn\'t match' : null,
              ),
              const SizedBox(height: 24),
              OutlinedButton(onPressed: _isActionLoading ? null : _updatePassword, child: const Text('Update Password')),
            ]),
            const SizedBox(height: 32),
            TextButton.icon(
              onPressed: () => context.read<AuthProvider>().logout().then((_) => context.go(RouteConstants.login)),
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              label: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(ColorScheme cs) => Container(color: cs.primaryContainer, child: Icon(Icons.person_rounded, size: 80, color: cs.primary));

  Widget _buildFormSection(BuildContext context, String title, GlobalKey<FormState> key, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(left: 8, bottom: 10), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF880E4F)))),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10))]),
          child: Form(key: key, child: Column(children: items)),
        ),
      ],
    );
  }
}
