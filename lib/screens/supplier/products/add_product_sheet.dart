import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/media_picker_service.dart';
import 'package:sipup_app/core/utils/after_build.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Add / edit a product: brand (admin suggestions or type your own), size
/// (chips or type your own), MRP, price in app, stock, optional description and up to 4 photos.
class AddProductController extends GetxController {
  final repo = SupplierRepository.to;
  final SupplierProduct? existing;
  AddProductController(this.existing);

  final formKey = GlobalKey<FormState>();
  final brand = TextEditingController();
  final size = TextEditingController();
  final mrp = TextEditingController();
  final price = TextEditingController();
  final stock = TextEditingController(text: '0');
  final description = TextEditingController(); // optional

  /// New photos (local paths) and kept server photos.
  final newImages = <String>[].obs;
  final keptImages = <String>[].obs;
  final isSaving = false.obs;
  final brandText = ''.obs;

  bool get isEdit => existing != null;
  int get photoCount => newImages.length + keptImages.length;

  @override
  void onInit() {
    super.onInit();
    repo.loadBrandSuggestions();
    final e = existing;
    if (e != null) {
      brand.text = e.brand;
      size.text = e.size;
      if (e.mrp != null) mrp.text = '${e.mrp}';
      if (e.appPrice != null) price.text = '${e.appPrice}';
      stock.text = '${e.stock}';
      description.text = e.description;
      keptImages.assignAll(e.images);
    }
    brandText.value = brand.text;
    brand.addListener(() => runAfterBuild(() {
          if (!isClosed) brandText.value = brand.text;
        }));
  }

  List<String> get brandMatches {
    final q = brandText.value.trim().toLowerCase();
    final all = repo.brandSuggestions;
    if (q.isEmpty) return all.take(8).toList();
    return all.where((b) => b.toLowerCase().contains(q) && b.toLowerCase() != q).take(6).toList();
  }

  bool get isNewBrand {
    final q = brandText.value.trim().toLowerCase();
    return q.isNotEmpty && !repo.brandSuggestions.any((b) => b.toLowerCase() == q);
  }

  Future<void> addPhoto() async {
    if (photoCount >= 4) {
      AppSnackbar.info('Max 4 photos', 'Remove a photo to add another.');
      return;
    }
    // Close the keyboard first: the picker sheet and camera open cleanly and
    // the layout does not jump while the picker is on screen.
    FocusManager.instance.primaryFocus?.unfocus();
    final file = await MediaPickerService.pick(title: 'Product photo', allowFile: false);
    if (file != null && !isClosed) newImages.add(file.path);
  }

  String? _number(String? v, String label, {bool required = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? 'Enter $label' : null;
    final n = int.tryParse(t);
    if (n == null || n <= 0) return '$label must be more than 0';
    return null;
  }

  String? mrpValidator(String? v) => _number(v, 'MRP', required: false);

  String? priceValidator(String? v) {
    final err = _number(v, 'price');
    if (err != null) return err;
    final m = int.tryParse(mrp.text.trim());
    final p = int.parse(v!.trim());
    if (m != null && p > m) return 'Price cannot be more than MRP';
    return null;
  }

  String? stockValidator(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n < 0) return 'Enter stock (0 or more)';
    return null;
  }

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    isSaving.value = true;
    try {
      final m = int.tryParse(mrp.text.trim());
      if (isEdit) {
        await repo.editProduct(
          existing!.id,
          brand: brand.text.trim(),
          size: size.text.trim(),
          mrp: m,
          price: int.parse(price.text.trim()),
          stock: int.parse(stock.text.trim()),
          description: description.text.trim(),
          newImagePaths: newImages,
          removeImages: existing!.images.where((u) => !keptImages.contains(u)).toList(),
        );
        Get.back<void>();
        AppSnackbar.success('Product updated', '${brand.text.trim()} ${size.text.trim()}');
      } else {
        await repo.addProduct(
          brand: brand.text.trim(),
          size: size.text.trim(),
          mrp: m,
          price: int.parse(price.text.trim()),
          stock: int.parse(stock.text.trim()),
          description: description.text.trim(),
          imagePaths: newImages,
        );
        Get.back<void>();
        AppSnackbar.success('Product added', 'Live for customers near your shop.');
      }
      repo.loadDashboard().ignore();
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save', e.message);
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [brand, size, mrp, price, stock, description]) {
      c.dispose();
    }
    super.onClose();
  }
}

class AddProductSheet extends StatelessWidget {
  final AddProductController controller;

  const AddProductSheet._(this.controller);

  static Future<void> show({SupplierProduct? existing}) async {
    final tag = 'product-${existing?.id ?? 'new'}-${DateTime.now().microsecondsSinceEpoch}';
    final c = Get.put(AddProductController(existing), tag: tag);
    await Get.bottomSheet<void>(
      AddProductSheet._(c),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
    // Wait for the close animation: the sheet's text fields still use the
    // controllers while it slides down.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    Get.delete<AddProductController>(tag: tag);
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    // Get.bottomSheet already lifts the sheet above the keyboard (it adds the
    // keyboard height as bottom padding itself). Adding it here again left a
    // big white gap above the keyboard, so there is no viewInsets padding here.
    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.92),
      decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26.r))),
      child: SafeArea(
        top: false,
        child: Form(
          key: c.formKey,
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 16.h),
            children: [
              Center(child: Container(width: 40.w, height: 4.h, decoration: BoxDecoration(color: ColorsPath.lightGrey, borderRadius: BorderRadius.circular(4.r)))),
              SizedBox(height: 12.h),
              Text(c.isEdit ? 'Edit product' : 'Add product', style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              Text('Customers near your shop see it at once.', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
              SizedBox(height: 14.h),
              LabeledTextField(
                label: 'Brand name',
                hint: 'Pick below or type your brand',
                controller: c.brand,
                icon: Icons.local_drink_outlined,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the brand' : null,
              ),
              Obx(() {
                final matches = c.brandMatches;
                return Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      for (final b in matches)
                        ActionChip(
                          label: Text(b, style: TextStyle(fontSize: 11.sp)),
                          onPressed: () => c.brand.text = b,
                          backgroundColor: ColorsPath.pillBackground,
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                      if (c.isNewBrand)
                        Chip(
                          avatar: Icon(Icons.add, size: 14.sp, color: ColorsPath.statusGreen),
                          label: Text('New brand "${c.brandText.value.trim()}"', style: TextStyle(fontSize: 11.sp)),
                          backgroundColor: ColorsPath.statusGreenBackground,
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                );
              }),
              SizedBox(height: 12.h),
              LabeledTextField(
                label: 'Size / Volume',
                hint: 'e.g. 1 L, 750 ml, 20L Can',
                controller: c.size,
                icon: Icons.straighten,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Enter the size';
                  if (!RegExp(r'^\d+(\.\d+)?\s*(ml|l|litre|liter|ltr)?', caseSensitive: false).hasMatch(t)) return 'Start with a number, e.g. 500 ml';
                  return null;
                },
              ),
              SizedBox(height: 6.h),
              Obx(() => Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      for (final s in c.repo.sizeSuggestions)
                        ActionChip(
                          label: Text(s, style: TextStyle(fontSize: 11.sp)),
                          onPressed: () => c.size.text = s,
                          backgroundColor: ColorsPath.pillBackground,
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  )),
              SizedBox(height: 12.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LabeledTextField(
                      label: 'MRP (₹)',
                      hint: 'e.g. 22',
                      controller: c.mrp,
                      keyboard: TextInputType.number,
                      isRequired: false,
                      isOptional: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: c.mrpValidator,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: LabeledTextField(
                      label: 'Price in app (₹)',
                      hint: 'e.g. 20',
                      controller: c.price,
                      keyboard: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: c.priceValidator,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              LabeledTextField(
                label: c.isEdit ? 'Stock' : 'Opening stock',
                hint: 'Units in your shop',
                controller: c.stock,
                icon: Icons.inventory_2_outlined,
                keyboard: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: c.stockValidator,
              ),
              SizedBox(height: 12.h),
              LabeledTextField(
                label: 'Description',
                hint: 'e.g. Sealed bottle, RO + UV purified. Shown on the product page.',
                controller: c.description,
                isRequired: false,
                isOptional: true,
                maxLines: 4,
                keyboard: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(600)],
              ),
              SizedBox(height: 14.h),
              Text('Product photos (up to 4)', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
              SizedBox(height: 8.h),
              Obx(() => SizedBox(
                    height: 76.w,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final url in c.keptImages) _thumb(Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined))), () => c.keptImages.remove(url)),
                        for (final path in c.newImages) _thumb(Image.file(File(path), fit: BoxFit.cover), () => c.newImages.remove(path)),
                        if (c.photoCount < 4)
                          GestureDetector(
                            onTap: c.addPhoto,
                            child: Container(
                              width: 76.w,
                              decoration: BoxDecoration(
                                color: ColorsPath.pillBackground,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(color: ColorsPath.pillBorder),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, color: ColorsPath.primary, size: 22.sp),
                                  Text('Add', style: TextStyle(fontSize: 10.sp, color: ColorsPath.primary, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  )),
              SizedBox(height: 18.h),
              Obx(() => GradientButton(
                    text: c.isEdit ? 'Save changes' : 'Add product',
                    icon: Icons.check_circle_outline,
                    isLoading: c.isSaving.value,
                    onPressed: c.isSaving.value ? null : c.save,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(Widget image, VoidCallback onRemove) {
    return Padding(
      padding: EdgeInsets.only(right: 8.w),
      child: Stack(
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(14.r), child: SizedBox(width: 76.w, height: 76.w, child: image)),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                padding: EdgeInsets.all(3.w),
                child: Icon(Icons.close, size: 12.sp, color: ColorsPath.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
