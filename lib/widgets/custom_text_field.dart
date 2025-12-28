import 'package:flutter/material.dart';

import '../config/theme.dart';

/// Campo de texto personalizado
class CustomTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool enabled;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  const CustomTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = false,
    this.keyboardType,
    this.onChanged,
    this.autofocus = false,
    this.focusNode,
    this.enabled = true,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          onChanged: onChanged,
          autofocus: autofocus,
          focusNode: focusNode,
          enabled: enabled,
          style: AppTextStyles.bodyStandard,
          decoration: InputDecoration(
            hintText: hintText,
            counterText: showCounter ? null : '',
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

/// Campo de texto multi-línea para notas
class MultilineTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool enabled;

  const MultilineTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.minLines = 3,
    this.maxLines = 10,
    this.maxLength,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
  });

  @override
  State<MultilineTextField> createState() => _MultilineTextFieldState();
}

class _MultilineTextFieldState extends State<MultilineTextField> {
  late TextEditingController _controller;
  int _characterCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _characterCount = _controller.text.length;
    _controller.addListener(_updateCount);
  }

  void _updateCount() {
    setState(() {
      _characterCount = _controller.text.length;
    });
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.labelText != null) ...[
          Text(
            widget.labelText!,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: _controller,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          onChanged: widget.onChanged,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          style: AppTextStyles.bodyStandard,
          decoration: InputDecoration(
            hintText: widget.hintText,
            counterText: '',
            alignLabelWithHint: true,
          ),
        ),
        if (widget.maxLength != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$_characterCount / ${widget.maxLength}',
              style: AppTextStyles.small.copyWith(
                color: _characterCount > (widget.maxLength! * 0.9)
                    ? AppColors.warningOrange
                    : AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Campo de búsqueda
class SearchTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const SearchTextField({
    super.key,
    this.controller,
    this.hintText,
    this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.bodyStandard,
      decoration: InputDecoration(
        hintText: hintText ?? 'Buscar...',
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.textTertiary,
        ),
        suffixIcon: controller?.text.isNotEmpty == true
            ? IconButton(
                icon: const Icon(Icons.close, color: AppColors.textTertiary),
                onPressed: () {
                  controller?.clear();
                  onClear?.call();
                },
              )
            : null,
        filled: true,
        fillColor: AppColors.backgroundSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingM,
          vertical: AppDimensions.paddingS,
        ),
      ),
    );
  }
}
