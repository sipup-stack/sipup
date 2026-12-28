import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/core/services/media_picker_service.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Tap-to-upload tile used for Aadhaar / selfie / shop photo / licence /
/// vehicle photo / logo. Shows a photo preview once picked.
class DocumentUploadCard extends StatelessWidget {
  final String title;
  final String hint;
  final PickedMedia? file;
  final VoidCallback onTap;
  final IconData icon;
  final double height;

  const DocumentUploadCard({
    super.key,
    required this.title,
    required this.file,
    required this.onTap,
    this.hint = 'Clear photo, all 4 corners visible',
    this.icon = Icons.add_a_photo_outlined,
    this.height = 140,
  });

  @override
  Widget build(BuildContext context) {
    final selected = file != null;
    final radius = BorderRadius.circular(17.r);

    return Material(
      color: ColorsPath.inputBackground,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: height.h,
          width: double.infinity,
          padding: EdgeInsets.all(10.w),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? ColorsPath.statusGreen : ColorsPath.lightBorder,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: selected ? _selected(file!) : _empty(),
        ),
      ),
    );
  }

  Widget _empty() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 40.w,
          width: 40.w,
          decoration: const BoxDecoration(
            color: ColorsPath.pillBackground,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: ColorsPath.primary, size: 20.sp),
        ),
        SizedBox(height: 7.h),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            color: ColorsPath.textDark,
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          hint,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: ColorsPath.grey, fontSize: 9.sp, height: 1.3),
        ),
        SizedBox(height: 6.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_upload_outlined, color: ColorsPath.primary, size: 13.sp),
            SizedBox(width: 4.w),
            Text(
              'Camera / Gallery / File',
              style: TextStyle(
                color: ColorsPath.primary,
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _selected(PickedMedia file) {
    final canPreview = file.isImage && file.path.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              width: double.infinity,
              color: ColorsPath.waveBack,
              child: canPreview
                  ? Image.file(
                      File(file.path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fileIcon(file),
                    )
                  : _fileIcon(file),
            ),
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ColorsPath.textDark,
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
        Row(
          children: [
            Icon(Icons.check_circle, size: 12.sp, color: ColorsPath.statusGreen),
            SizedBox(width: 4.w),
            Expanded(
              child: Text(
                '${file.name} • ${file.sizeLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: ColorsPath.grey, fontSize: 9.sp),
              ),
            ),
            Icon(Icons.edit_outlined, color: ColorsPath.primary, size: 14.sp),
          ],
        ),
      ],
    );
  }

  Widget _fileIcon(PickedMedia file) {
    return Icon(
      file.extension == 'pdf' ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
      color: ColorsPath.primary,
      size: 32.sp,
    );
  }
}
