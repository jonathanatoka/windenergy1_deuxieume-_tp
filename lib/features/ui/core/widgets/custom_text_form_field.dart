import 'package:material_ui/material_ui.dart';
import 'package:windenergy/features/ui/core/themes/default.dart';

class CustomTextFormField extends StatelessWidget{
 final TextEditingController? controller;
 final String hintText;
 final TextInputType? textInputType;
 final Iterable<String>? autofillHints;
 final bool obscuredText;
 final String? Function(String?)? validator;
 const CustomTextFormField({
  super.key,
  this.hintText = "",
  this.obscuredText = false,
  this.autofillHints,
  this.textInputType,
  this.controller,
  this.validator
 });

 @override
 Widget build(BuildContext context) {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
   borderRadius: BorderRadius.circular(12),
   borderSide: BorderSide(color: color, width: width),
  );
  return   TextFormField(
   controller: controller,
   keyboardType: textInputType,
   textInputAction: TextInputAction.next,
   autofillHints: autofillHints,
   decoration: InputDecoration(
    hintText: hintText,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(DefaultColors.border),
    focusedBorder: border(DefaultColors.accent, 2),
    errorBorder: border(DefaultColors.error),
    focusedErrorBorder: border(DefaultColors.error, 2),
   ),
   validator: validator,
  );
 }
}

class EmailFormField extends CustomTextFormField{
 EmailFormField({
  super.key,
  super.controller
 }):super(
     autofillHints: const [AutofillHints.email],
     hintText: "email",
     obscuredText: false,
     textInputType: TextInputType.emailAddress,
     validator: (v) {
      final value = v?.trim() ?? '';
      if (value.isEmpty) return 'Enter your email address.';
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
       return 'Invalid email address.';
      }
      return null;
     }
 );
}

class PasswordFormField extends CustomTextFormField{
 PasswordFormField({
  super.key,
  super.controller
 }):super(
  autofillHints: const [AutofillHints.email],
  hintText: "••••••••",
  obscuredText: true,
  validator: (v) => (v == null || v.isEmpty) ? 'Enter your password.' : null,
 );
}

class StringFormField extends CustomTextFormField{
 const StringFormField({
  super.key,
  super.controller,
  super.hintText
 }):super(
  autofillHints: const [AutofillHints.email],
  obscuredText: false,
  textInputType: TextInputType.emailAddress,
 );
}
