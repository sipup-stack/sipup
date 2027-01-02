import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/screens/customer/address/address_tile.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';

/// Account → Saved addresses: add, edit, delete, set primary.
class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionService.to;
    return AppScaffold(
      header: const AppHeader(title: 'Saved addresses'),
      onRefresh: session.loadAddresses,
      bottomBar: BottomActionBar(children: [
        GradientButton(text: 'Add new address', icon: Icons.add_location_alt_outlined, onPressed: AddressFlow.addNew),
      ]),
      children: [
        Obx(() {
          if (session.addresses.isEmpty) {
            return MessageView(
                art: Art.pin,
              icon: Icons.location_off_outlined,
              title: 'No saved address',
              message: 'Add your home or office to order in seconds.',
              actionText: 'Add address',
              onAction: AddressFlow.addNew,
            );
          }
          return Column(
            children: [
              for (final a in session.addresses)
                Padding(padding: EdgeInsets.only(bottom: 10.h), child: AddressTile(address: a)),
            ],
          );
        }),
      ],
    );
  }
}
