import 'package:material_ui/material_ui.dart';
import 'package:windenergy/features/ui/core/themes/default.dart';

class HintLabel1 extends StatelessWidget{
  final String text;
  const HintLabel1({super.key, this.text=""});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 16, height: 1.5, color: DefaultColors.muted),
    );
  }
}

class HintLabel2 extends StatelessWidget{
  final String text;
  const HintLabel2({super.key, this.text=""});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 15, height: 1.5, color: DefaultColors.muted),
    );
  }
}