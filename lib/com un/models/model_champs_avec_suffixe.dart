import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ModelChampsAvecSuffixe extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final String? label;
  final bool obscureText;
  final TextInputType keyboardType;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;
  final FormFieldValidator<String>? validator;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;
  final EdgeInsetsGeometry contentPadding;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final Color fillColor;
  final BorderRadius borderRadius;
  final double borderWidth;
  final Color borderColor;
  final Color? focusedBorderColor;
  final IconData prefixIcon;
  final Color? prefixIconColor;
  final IconData? suffixIcon;
  final Color? suffixIconColor;
  final VoidCallback? onSuffixIconPressed;
  final bool showSuffixIconButton;
  final double? prefixIconSize;
  final double? suffixIconSize;

  const ModelChampsAvecSuffixe({
    Key? key,
    this.controller,
    this.hint = '',
    this.label,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    this.textStyle,
    this.hintStyle,
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    required this.prefixIcon,
    this.prefixIconColor,
    this.suffixIcon,
    this.suffixIconColor,
    this.onSuffixIconPressed,
    this.showSuffixIconButton = false,
    this.prefixIconSize = 20,
    this.suffixIconSize = 20, required Null Function() onTap ,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultTextStyle = TextStyle(
      fontSize: 16,
      color: Colors.black87,
      fontWeight: FontWeight.normal,
    );

    final defaultHintStyle = TextStyle(
      fontSize: 16,
      color: Colors.black38,
      fontWeight: FontWeight.normal,
    );

    final defaultIconColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white70
        : Colors.black54;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              label!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: hintStyle ?? defaultHintStyle,
            filled: true,
            fillColor: fillColor,
            contentPadding: contentPadding,
            border: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(
                color: borderColor,
                width: borderWidth,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(
                color: borderColor,
                width: borderWidth,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(
                color: focusedBorderColor ?? Theme.of(context).primaryColor,
                width: borderWidth,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(
                color: Colors.red,
                width: borderWidth,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(
                color: Colors.red,
                width: borderWidth,
              ),
            ),
            isDense: true,
            prefixIcon: Icon(
              prefixIcon,
              color: prefixIconColor ?? defaultIconColor,
              size: prefixIconSize,
            ),
            suffixIcon: suffixIcon == null
                ? null
                : showSuffixIconButton
                    ? IconButton(
                        icon: Icon(
                          suffixIcon,
                          color: suffixIconColor ?? defaultIconColor,
                          size: suffixIconSize,
                        ),
                        onPressed: onSuffixIconPressed,
                      )
                    : Icon(
                        suffixIcon,
                        color: suffixIconColor ?? defaultIconColor,
                        size: suffixIconSize,
                      ),
          ),
          style: textStyle ?? defaultTextStyle,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          validator: validator,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          minLines: minLines,
          maxLength: maxLength,
          autofocus: autofocus,
          enabled: enabled,
          readOnly: readOnly,
          focusNode: focusNode,
          textCapitalization: textCapitalization,
        ),
      ],
    );
  }
}