// ignore_for_file: must_be_immutable

import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';

/// The app's text field look, also for dropdowns and multi-line notes.
InputDecoration appInputDecoration(BuildContext context, {String? hintText}) {
  final theme = Theme.of(context);
  final tint = theme.brightness == Brightness.dark ? Colors.white : Colors.black;
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    hintText: hintText,
    hintStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.withValues(alpha: 0.6)),
    enabledBorder: border(tint.withValues(alpha: 0.05), 1),
    focusedBorder: border(theme.colorScheme.primary.withValues(alpha: 0.5), 1.5),
    errorBorder: border(Colors.redAccent, 1),
    focusedErrorBorder: border(Colors.redAccent, 1.5),
    fillColor: tint.withValues(alpha: 0.03),
    filled: true,
  );
}

class CustomTextfield extends StatefulWidget {
  CustomTextfield({
    super.key,
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.showSuffix = false,
    this.obscure = false,
    this.height,
    this.enabled = true,
    this.suffixIcon,
    this.initialValue,
    this.onChanged,
    this.validator,
    this.label,
    this.maxLines = 1,
    this.minLines = 1,
    this.keyboardType = TextInputType.text,
    this.fillColor,
  }) : assert(maxLines > 0),
       assert(minLines > 0),
       assert(maxLines >= minLines),
       assert(controller != null || initialValue != null);

  final TextEditingController? controller;
  final String? hintText, initialValue, label;
  final Widget? prefixIcon, suffixIcon;
  final bool showSuffix;
  final double? height;
  final Color? fillColor;
  bool obscure, enabled;
  final int maxLines, minLines;
  final Function(String)? onChanged;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;

  @override
  State<CustomTextfield> createState() => _CustomTextfieldState();
}

class _CustomTextfieldState extends State<CustomTextfield> {
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      obscureText: widget.obscure,
      initialValue: widget.initialValue,
      cursorColor: Theme.of(context).colorScheme.primary,
      onChanged: widget.onChanged,
      validator: widget.validator,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
      decoration: appInputDecoration(context, hintText: widget.hintText).copyWith(
        prefixIcon: widget.prefixIcon,
        labelText: widget.label,
        labelStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(),
        suffixIcon:
            widget.suffixIcon ??
            (widget.showSuffix
                ? GestureDetector(
                    onTap: () {
                      setState(() {
                        widget.obscure = !widget.obscure;
                      });
                    },
                    child: Icon(
                      widget.obscure ? EvaIcons.eyeOff : EvaIcons.eye,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  )
                : null),
        enabled: widget.enabled,
        fillColor: widget.fillColor,
      ),
    );
  }
}
