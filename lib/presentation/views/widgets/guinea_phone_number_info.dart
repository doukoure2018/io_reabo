import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:provider/provider.dart';

class GuineaPhoneInputField extends StatefulWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final String? errorText;
  final bool enabled;
  final String hintText;

  const GuineaPhoneInputField({
    Key? key,
    required this.controller,
    this.validator,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.hintText = '621-091-895',
  }) : super(key: key);

  @override
  _GuineaPhoneInputFieldState createState() => _GuineaPhoneInputFieldState();
}

class _GuineaPhoneInputFieldState extends State<GuineaPhoneInputField> {
  late SMSAuthProvider _smsProvider;

  @override
  void initState() {
    super.initState();
    // Écouter les changements pour formater automatiquement
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _smsProvider = Provider.of<SMSAuthProvider>(context, listen: false);
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final formatted = _smsProvider.formatPhoneForInput(text);

    if (formatted != text) {
      // Sauvegarder la position du curseur
      int cursorPos = widget.controller.selection.baseOffset;

      // Mettre à jour le texte
      widget.controller.value = widget.controller.value.copyWith(
        text: formatted,
        selection: TextSelection.collapsed(
          offset: formatted.length.clamp(0, formatted.length),
        ),
      );
    }

    // Appeler la callback onChanged si définie
    if (widget.onChanged != null) {
      widget.onChanged!(formatted);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      maxLength: 11, // XXX-XXX-XXX = 11 caractères
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.2,
        color: ColorManager.darkGrey,
      ),
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: TextStyle(
          color: ColorManager.grey.withOpacity(0.6),
          fontSize: 18,
          letterSpacing: 1.2,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ColorManager.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '+224',
                  style: TextStyle(
                    color: ColorManager.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.phone,
                color: ColorManager.primary,
                size: 20,
              ),
            ],
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ColorManager.grey.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ColorManager.grey.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ColorManager.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ColorManager.error, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ColorManager.error, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        counterText: '', // Masquer le compteur de caractères
        errorText: widget.errorText,
        errorStyle: TextStyle(
          color: ColorManager.error,
          fontSize: 12,
        ),
      ),
      validator: widget.validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez saisir votre numéro';
            }

            final error = _smsProvider.getPhoneValidationError(value);
            return error.isEmpty ? null : error;
          },
    );
  }
}
