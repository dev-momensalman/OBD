import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_colors.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/core/widgets/curved_page_header.dart';

/// Shared vehicle details form body used by both [AddVehiclePage] and [EditVehiclePage].
class VehicleFormBody extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController nicknameController;
  final TextEditingController energyController;
  final TextEditingController mileageController;
  final TextEditingController vinController;
  final String distanceUnit;
  final ValueChanged<String> onDistanceUnitChanged;
  final bool showPlaceholders;
  final bool showVinTools;
  final VoidCallback? onFieldChanged;
  final VoidCallback? onShowVinHelper;
  final Widget? bottomSection;

  const VehicleFormBody({
    super.key,
    required this.nameController,
    required this.nicknameController,
    required this.energyController,
    required this.mileageController,
    required this.vinController,
    required this.distanceUnit,
    required this.onDistanceUnitChanged,
    this.showPlaceholders = false,
    this.showVinTools = false,
    this.onFieldChanged,
    this.onShowVinHelper,
    this.bottomSection,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Expanded(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FormLabel(l10n.vehicleNameLabel),
            const SizedBox(height: 6),
            _VehicleInputBox(
              controller: nameController,
              hintText: showPlaceholders ? l10n.vehicleNameHint : null,
              onClear: showPlaceholders ? onFieldChanged : null,
            ),
            const SizedBox(height: 18),
            _FormLabel(l10n.nicknameLabel),
            const SizedBox(height: 6),
            _VehicleInputBox(
              controller: nicknameController,
              hintText: showPlaceholders ? l10n.nicknameHint : null,
              onClear: showPlaceholders ? onFieldChanged : null,
            ),
            const SizedBox(height: 18),
            _FormLabel(l10n.energySourceLabel),
            const SizedBox(height: 6),
            _VehicleInputBox(
              controller: energyController,
              hintText: showPlaceholders ? l10n.energySourceHint : null,
              onClear: showPlaceholders ? onFieldChanged : null,
            ),
            const SizedBox(height: 18),
            _FormLabel(l10n.mileageLabel),
            const SizedBox(height: 6),
            _FieldFrame(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: mileageController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.inter(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: showPlaceholders ? '84,000' : null,
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          color: const Color(0xFF777777),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  DistanceUnitToggle(
                    selectedUnit: distanceUnit,
                    onChanged: onDistanceUnitChanged,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (showVinTools)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FormLabel(l10n.vinOptionalLabel),
                  Text(
                    '${vinController.text.length}/17',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              )
            else
              _FormLabel(l10n.vinLabel),
            const SizedBox(height: 6),
            _FieldFrame(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: vinController,
                      maxLength: 17,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => onFieldChanged?.call(),
                      style: GoogleFonts.inter(
                        fontSize: showVinTools ? 15 : 14,
                        letterSpacing: showVinTools ? 1.2 : 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: showVinTools ? l10n.vinHint : null,
                        hintStyle: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (showVinTools && onShowVinHelper != null)
                    IconButton(
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 20,
                        color: AppColors.brandPrimary,
                      ),
                      onPressed: onShowVinHelper,
                    ),
                ],
              ),
            ),
            if (showVinTools) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      l10n.vinHelper,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (bottomSection != null) bottomSection!,
          ],
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String text;

  const _FormLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF1F2A44),
      ),
    );
  }
}

class _FieldFrame extends StatelessWidget {
  final Widget child;

  const _FieldFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.25),
        ),
      ),
      child: child,
    );
  }
}

class _VehicleInputBox extends StatelessWidget {
  final TextEditingController controller;
  final String? hintText;
  final VoidCallback? onClear;

  const _VehicleInputBox({
    required this.controller,
    this.hintText,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: GoogleFonts.inter(fontSize: 15),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: GoogleFonts.inter(
                  fontSize: 15,
                  color: const Color(0xFF777777),
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (onClear != null && controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onClear!();
              },
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
