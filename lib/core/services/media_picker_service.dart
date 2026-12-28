import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// A picked photo or document, independent of the plugin that produced it.
class PickedMedia {
  final String name;
  final String path;
  final int sizeBytes;

  const PickedMedia({required this.name, required this.path, required this.sizeBytes});

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  }

  bool get isImage => AppConstants.imageExtensions.contains(extension) ||
      ['heic', 'webp'].contains(extension);

  String get sizeLabel {
    final mb = sizeBytes / (1024 * 1024);
    if (mb < 0.1) return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    return '${mb.toStringAsFixed(1)} MB';
  }
}

enum MediaSource { camera, gallery, file }

/// Camera / gallery / file picker with one consistent chooser sheet and
/// size validation. Used for Aadhaar, selfie, shop photo, licence, vehicle
/// photo and custom-packaging logo.
class MediaPickerService {
  MediaPickerService._();

  static final ImagePicker _imagePicker = ImagePicker();

  /// Shows "Take photo / Choose from gallery / Upload file" and returns the pick.
  ///
  /// * [allowFile] – also allow PDF/JPG/PNG documents (Aadhaar, licence…).
  /// * [cameraOnly] – selfies must be live photos.
  /// * [frontCamera] – open the selfie camera.
  static Future<PickedMedia?> pick({
    required String title,
    bool allowFile = true,
    bool cameraOnly = false,
    bool frontCamera = false,
  }) async {
    // Untyped on purpose: a typed Get.bottomSheet<T> can throw when the sheet is
    // closed by a swipe / back press.
    final Object? picked = cameraOnly
        ? MediaSource.camera
        : await Get.bottomSheet(
            _SourceSheet(title: title, allowFile: allowFile),
            backgroundColor: Colors.transparent,
          );
    if (picked is! MediaSource) return null;
    final source = picked;

    try {
      final media = source == MediaSource.file
          ? await _pickFile()
          : await _pickImage(source, frontCamera: frontCamera);
      if (media == null) return null;

      if (media.sizeBytes > AppConstants.maxUploadMb * 1024 * 1024) {
        AppSnackbar.error(
          'File too large',
          'Please select a file smaller than ${AppConstants.maxUploadMb} MB.',
        );
        return null;
      }
      return media;
    } catch (_) {
      AppSnackbar.error(
        'Unable to open',
        'Please allow camera / photo access in Settings and try again.',
      );
      return null;
    }
  }

  static Future<PickedMedia?> _pickImage(MediaSource source, {required bool frontCamera}) async {
    final file = await _imagePicker.pickImage(
      source: source == MediaSource.camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: frontCamera ? CameraDevice.front : CameraDevice.rear,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (file == null) return null;
    return PickedMedia(name: file.name, path: file.path, sizeBytes: await file.length());
  }

  static Future<PickedMedia?> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConstants.documentExtensions,
      withData: false,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    return PickedMedia(name: file.name, path: file.path ?? '', sizeBytes: file.size);
  }
}

class _SourceSheet extends StatelessWidget {
  final String title;
  final bool allowFile;

  const _SourceSheet({required this.title, required this.allowFile});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              _option(Icons.photo_camera_outlined, 'Take photo', 'Use camera', MediaSource.camera),
              _option(Icons.photo_library_outlined, 'Choose from gallery', 'JPG / PNG', MediaSource.gallery),
              if (allowFile)
                _option(
                  Icons.upload_file_outlined,
                  'Upload file',
                  'PDF, JPG or PNG · max ${AppConstants.maxUploadMb} MB',
                  MediaSource.file,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(IconData icon, String label, String hint, MediaSource source) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => Get.back(result: source),
      leading: Container(
        height: 40.w,
        width: 40.w,
        decoration: BoxDecoration(
          color: ColorsPath.pillBackground,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Icon(icon, color: ColorsPath.primary, size: 20.sp),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w700,
          color: ColorsPath.textPrimary,
        ),
      ),
      subtitle: Text(hint, style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
    );
  }
}
