import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_colors.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/core/widgets/curved_page_header.dart';
import 'package:obd_vision/features/vehicle/domain/entities/vehicle_entity.dart';
import 'package:obd_vision/features/vehicle/presentation/bloc/vehicle_cubit.dart';
import '../widgets/vehicle_form_body.dart';

/// Add Vehicle Page (Figma Node 446:4069)
/// Allows user to input vehicle name, nickname, energy source, mileage with unit toggle [km|mi],
/// and 17-character VIN with camera scanner shortcut.
class AddVehiclePage extends StatefulWidget {
  const AddVehiclePage({super.key});

  @override
  State<AddVehiclePage> createState() => _AddVehiclePageState();
}

class _AddVehiclePageState extends State<AddVehiclePage> {
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _energyController = TextEditingController(text: 'Petrol');
  final _mileageController = TextEditingController();
  final _vinController = TextEditingController();

  String _distanceUnit = 'km';

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _energyController.dispose();
    _mileageController.dispose();
    _vinController.dispose();
    super.dispose();
  }

  void _showVinHelperDialog() {
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text(context.l10n.vinHelperTitle),
        content: Text(context.l10n.vinHelper),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(),
            child: Text(context.l10n.cancelButton),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _vinController.text = 'JTDBR32E820194821');
              Navigator.of(dlgCtx).pop();
            },
            child: Text(context.l10n.fillSampleVin),
          ),
        ],
      ),
    );
  }

  void _submit() {
    final rawName = _nameController.text.trim();
    if (rawName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.enterVehicleNameError)),
      );
      return;
    }
    final parts = rawName.split(' ');
    final brand = parts.first;
    final modelYear = RegExp(r'\d{4}').firstMatch(rawName)?.group(0) ??
        DateTime.now().year.toString();
    final mileageText = _mileageController.text.trim().isEmpty
        ? '0 $_distanceUnit'
        : '${_mileageController.text.trim()} $_distanceUnit';

    final entity = VehicleEntity(
      id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
      name: rawName,
      nickname:
          _nicknameController.text.trim().isEmpty ? rawName : _nicknameController.text.trim(),
      brand: brand,
      modelYear: modelYear,
      fuelType: _energyController.text.trim().isEmpty
          ? 'Petrol'
          : _energyController.text.trim(),
      mileage: mileageText,
      plateNumber: 'NEW',
      vin: _vinController.text.trim().isEmpty
          ? 'PENDINGVIN0000000'
          : _vinController.text.trim().toUpperCase(),
    );

    context.readOrNull<VehicleCubit>()?.addVehicle(entity);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          CurvedPageHeader(title: context.l10n.addVehicleTitle),
          VehicleFormBody(
            nameController: _nameController,
            nicknameController: _nicknameController,
            energyController: _energyController,
            mileageController: _mileageController,
            vinController: _vinController,
            distanceUnit: _distanceUnit,
            onDistanceUnitChanged: (unit) => setState(() => _distanceUnit = unit),
            showPlaceholders: true,
            showVinTools: true,
            onFieldChanged: () => setState(() {}),
            onShowVinHelper: _showVinHelperDialog,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  context.l10n.addVehicleTitle,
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
