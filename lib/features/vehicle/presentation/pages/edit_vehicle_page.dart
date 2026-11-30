import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_colors.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/core/widgets/curved_page_header.dart';
import 'package:obd_vision/features/vehicle/domain/entities/vehicle_entity.dart';
import 'package:obd_vision/features/vehicle/presentation/bloc/vehicle_cubit.dart';
import '../widgets/vehicle_form_body.dart';

/// Edit Vehicle Page (Figma Node 325:2164)
/// Enables editing vehicle nickname, mileage, energy source, and deleting vehicle.
class EditVehiclePage extends StatefulWidget {
  final Map<String, dynamic>? initialVehicle;

  const EditVehiclePage({
    super.key,
    this.initialVehicle,
  });

  @override
  State<EditVehiclePage> createState() => _EditVehiclePageState();
}

class _EditVehiclePageState extends State<EditVehiclePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _nicknameController;
  late final TextEditingController _energyController;
  late final TextEditingController _mileageController;
  late final TextEditingController _vinController;

  String _distanceUnit = 'km';

  @override
  void initState() {
    super.initState();
    final v = widget.initialVehicle ?? const <String, dynamic>{};
    _nameController =
        TextEditingController(text: v['name'] as String? ?? 'Corolla 2018');
    _nicknameController = TextEditingController(
      text: v['nickname'] as String? ?? 'My daily car',
    );
    _energyController =
        TextEditingController(text: v['fuel'] as String? ?? 'Petrol');
    _mileageController =
        TextEditingController(text: v['mileage'] as String? ?? '84,200');
    _vinController = TextEditingController(
      text: v['vin'] as String? ?? 'JTDBR32E820194821',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _energyController.dispose();
    _mileageController.dispose();
    _vinController.dispose();
    super.dispose();
  }

  void _delete() {
    final id = widget.initialVehicle?['id'] as String? ?? 'veh_01';
    context.readOrNull<VehicleCubit>()?.deleteVehicle(id);
    Navigator.of(context).pop();
  }

  void _save() {
    final id = widget.initialVehicle?['id'] as String? ?? 'veh_01';
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      final mileageRaw = _mileageController.text.trim();
      final updated = VehicleEntity(
        id: id,
        name: name,
        nickname: _nicknameController.text.trim().isEmpty
            ? name
            : _nicknameController.text.trim(),
        brand:
            widget.initialVehicle?['brand'] as String? ?? name.split(' ').first,
        modelYear: RegExp(r'\d{4}').firstMatch(name)?.group(0) ?? '2018',
        fuelType: _energyController.text.trim(),
        mileage: mileageRaw.contains('km') || mileageRaw.contains('mi')
            ? mileageRaw
            : '$mileageRaw $_distanceUnit',
        plateNumber: widget.initialVehicle?['plate'] as String? ?? '4821 KSA',
        vin: _vinController.text.trim().toUpperCase(),
        isCurrent: widget.initialVehicle?['isCurrent'] as bool? ?? true,
      );
      context.readOrNull<VehicleCubit>()?.updateVehicle(updated);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          CurvedPageHeader(title: context.l10n.editVehicleTitle),
          VehicleFormBody(
            nameController: _nameController,
            nicknameController: _nicknameController,
            energyController: _energyController,
            mileageController: _mileageController,
            vinController: _vinController,
            distanceUnit: _distanceUnit,
            onDistanceUnitChanged: (unit) => setState(() => _distanceUnit = unit),
            bottomSection: Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Center(
                child: TextButton.icon(
                  onPressed: _delete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.errorRed,
                    size: 18,
                  ),
                  label: Text(
                    context.l10n.deleteVehicle,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.errorRed,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  context.l10n.saveChanges,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
