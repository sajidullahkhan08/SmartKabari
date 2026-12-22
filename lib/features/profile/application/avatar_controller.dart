import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';

/// Maximum accepted avatar size in bytes. The picker also bounds dimensions
/// and JPEG quality so normal photos stay well below this.
const maxAvatarBytes = 2 * 1024 * 1024;

/// Picks an image from [source] and returns its bytes, or null when the user
/// cancels. Isolated behind a provider so tests never touch the plugin.
typedef AvatarBytesPicker = Future<Uint8List?> Function(ImageSource source);

Future<Uint8List?> pickAvatarBytes(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 82,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return file.readAsBytes();
}

final avatarPickerProvider =
    Provider<AvatarBytesPicker>((ref) => pickAvatarBytes);

/// Signed URL for an avatar object key. Resolves to null on any failure so
/// the avatar falls back to initials.
final avatarUrlProvider =
    FutureProvider.autoDispose.family<String?, String>((ref, path) async {
  if (path.isEmpty) return null;
  try {
    return await ref.watch(profileRepositoryProvider).avatarUrl(path);
  } catch (_) {
    return null;
  }
});

class AvatarState {
  const AvatarState({this.uploading = false, this.failure});

  final bool uploading;
  final AppFailure? failure;
}

final avatarControllerProvider =
    NotifierProvider.autoDispose<AvatarController, AvatarState>(
        AvatarController.new);

/// Uploads or removes the signed-in user's profile picture and keeps the
/// signed-in profile (and avatar URL cache) in sync.
class AvatarController extends AutoDisposeNotifier<AvatarState> {
  bool _disposed = false;

  @override
  AvatarState build() {
    ref.onDispose(() => _disposed = true);
    return const AvatarState();
  }

  void clearFailure() {
    if (_disposed || state.failure == null) return;
    state = AvatarState(uploading: state.uploading);
  }

  /// Opens the picker for [source] and uploads the chosen image. Returns true
  /// when a new photo was saved. Cancelling the picker is a no-op.
  Future<bool> pickAndUpload(ImageSource source) async {
    if (_disposed || state.uploading) return false;
    final picker = ref.read(avatarPickerProvider);
    Uint8List? bytes;
    try {
      bytes = await picker(source);
    } on PlatformException {
      if (!_disposed) {
        state = const AvatarState(
          failure: AppFailure(
            code: 'AVATAR_PERMISSION',
            message:
                'Allow photo access in system settings to change your picture.',
            isRetryable: false,
          ),
        );
      }
      return false;
    } catch (_) {
      if (!_disposed) {
        state = const AvatarState(
          failure: AppFailure(
            code: 'AVATAR_PICKER',
            message: 'Could not open your photos. Please try again.',
            isRetryable: true,
          ),
        );
      }
      return false;
    }
    if (bytes == null) return false;
    return upload(bytes);
  }

  Future<bool> upload(Uint8List bytes) async {
    if (_disposed || state.uploading) return false;
    if (bytes.isEmpty) return false;
    if (bytes.length > maxAvatarBytes) {
      state = const AvatarState(
        failure: AppFailure(
          code: 'AVATAR_TOO_LARGE',
          message: 'Image is too large. Choose a photo under 2 MB.',
          isRetryable: false,
        ),
      );
      return false;
    }
    state = const AvatarState(uploading: true);
    try {
      await ref.read(profileRepositoryProvider).uploadAvatar(
            bytes: bytes,
            contentType: 'image/jpeg',
          );
      await _refreshProfile();
      return true;
    } on AppFailure catch (failure) {
      if (!_disposed) state = AvatarState(failure: failure);
      return false;
    } catch (_) {
      if (!_disposed) {
        state = const AvatarState(
          failure: AppFailure(
            code: 'UNKNOWN',
            message: 'Could not update your photo. Please try again.',
            isRetryable: true,
          ),
        );
      }
      return false;
    }
  }

  Future<bool> remove() async {
    if (_disposed || state.uploading) return false;
    state = const AvatarState(uploading: true);
    try {
      await ref.read(profileRepositoryProvider).removeAvatar();
      await _refreshProfile();
      return true;
    } on AppFailure catch (failure) {
      if (!_disposed) state = AvatarState(failure: failure);
      return false;
    } catch (_) {
      if (!_disposed) {
        state = const AvatarState(
          failure: AppFailure(
            code: 'UNKNOWN',
            message: 'Could not remove your photo. Please try again.',
            isRetryable: true,
          ),
        );
      }
      return false;
    }
  }

  Future<void> _refreshProfile() async {
    ref.invalidate(avatarUrlProvider);
    try {
      await ref.read(authControllerProvider.notifier).refresh();
    } catch (_) {
      // The change is saved; the profile will refresh on the next load.
    }
    if (!_disposed) state = const AvatarState();
  }
}
