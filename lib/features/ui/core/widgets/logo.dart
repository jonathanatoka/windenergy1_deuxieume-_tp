import 'package:material_ui/material_ui.dart';
import 'package:windenergy/features/ui/core/themes/default.dart';

class Logo extends StatelessWidget{
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: DefaultColors.accent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.wind_power, color: Colors.white, size: 28),
    );
  }
}