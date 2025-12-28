import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../models/signature.dart';
import '../providers/settings_provider.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_indicator.dart';

class SignaturesManagerScreen extends StatefulWidget {
  const SignaturesManagerScreen({super.key});

  @override
  State<SignaturesManagerScreen> createState() =>
      _SignaturesManagerScreenState();
}

class _SignaturesManagerScreenState extends State<SignaturesManagerScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          AppStrings.mySignatures,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          if (settings.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          if (settings.signatures.isEmpty) {
            return _buildEmptyState();
          }

          return _buildSignaturesList(settings);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSignatureDialog(),
        backgroundColor: AppColors.primaryOrange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.draw_outlined,
              size: 80,
              color: AppColors.textTertiary.withOpacity(0.5),
            ),
            const SizedBox(height: AppDimensions.paddingL),
            Text(
              AppStrings.noSignatures,
              style: AppTextStyles.titleSecondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingS),
            Text(
              'Crea tu primera firma para usarla en los informes',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignaturesList(SettingsProvider settings) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.screenMargin),
      itemCount: settings.signatures.length,
      itemBuilder: (context, index) {
        final signature = settings.signatures[index];
        return _buildSignatureCard(signature, settings);
      },
    );
  }

  Widget _buildSignatureCard(Signature signature, SettingsProvider settings) {
    final preview = signature.content.length > 80
        ? '${signature.content.substring(0, 80)}...'
        : signature.content;

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.cardSpacing),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        boxShadow: AppShadows.cardShadow,
        border: signature.isDefault
            ? Border.all(color: AppColors.primaryOrange, width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Row(
          children: [
            // Radio button
            Radio<String>(
              value: signature.id,
              groupValue: settings.signatures
                  .firstWhere((s) => s.isDefault, orElse: () => signature)
                  .id,
              onChanged: (value) {
                if (value != null) {
                  _setDefaultSignature(signature.id);
                }
              },
            ),

            // Contenido
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          signature.name,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (signature.isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Predeterminada',
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.primaryOrange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    style: AppTextStyles.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Acciones
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.textSecondary),
              onPressed: () => _showSignatureDialog(signature: signature),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.alertRed),
              onPressed: () => _confirmDelete(signature),
            ),
          ],
        ),
      ),
    );
  }

  void _showSignatureDialog({Signature? signature}) {
    final isEditing = signature != null;
    final nameController = TextEditingController(text: signature?.name ?? '');
    final contentController =
        TextEditingController(text: signature?.content ?? '');
    bool isDefault = signature?.isDefault ?? false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
          ),
          title: Text(isEditing
              ? AppStrings.editSignature
              : AppStrings.createSignature),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: nameController,
                  labelText: AppStrings.signatureName,
                  hintText: AppStrings.signatureNamePlaceholder,
                ),
                const SizedBox(height: AppDimensions.paddingM),
                MultilineTextField(
                  controller: contentController,
                  labelText: AppStrings.signatureContent,
                  hintText: AppStrings.signatureContentPlaceholder,
                  minLines: 4,
                  maxLines: 6,
                ),
                const SizedBox(height: AppDimensions.paddingM),
                Row(
                  children: [
                    Checkbox(
                      value: isDefault,
                      onChanged: (value) {
                        setDialogState(() => isDefault = value ?? false);
                      },
                    ),
                    Expanded(
                      child: Text(
                        AppStrings.setAsDefault,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                AppStrings.cancel,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  _showErrorToast(AppStrings.errorEmptyName);
                  return;
                }

                Navigator.pop(context);

                if (isEditing) {
                  _updateSignature(
                    signature,
                    nameController.text.trim(),
                    contentController.text,
                    isDefault,
                  );
                } else {
                  _createSignature(
                    nameController.text.trim(),
                    contentController.text,
                    isDefault,
                  );
                }
              },
              child: const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createSignature(
      String name, String content, bool isDefault) async {
    final signature = Signature(
      name: name,
      content: content,
      isDefault: isDefault,
    );

    await context.read<SettingsProvider>().addSignature(signature);
    _showSuccessToast(AppStrings.toastSaved);
  }

  Future<void> _updateSignature(
    Signature original,
    String name,
    String content,
    bool isDefault,
  ) async {
    final updated = original.copyWith(
      name: name,
      content: content,
      isDefault: isDefault,
    );

    await context.read<SettingsProvider>().updateSignature(updated);
    _showSuccessToast(AppStrings.toastSaved);
  }

  Future<void> _setDefaultSignature(String id) async {
    await context.read<SettingsProvider>().setDefaultSignature(id);
  }

  void _confirmDelete(Signature signature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        ),
        title: const Text(AppStrings.deleteConfirmTitle),
        content: Text('¿Eliminar la firma "${signature.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteSignature(signature);
            },
            child: const Text(
              AppStrings.delete,
              style: TextStyle(color: AppColors.alertRed),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSignature(Signature signature) async {
    await context.read<SettingsProvider>().deleteSignature(signature.id);
    _showSuccessToast(AppStrings.toastDeleted);
  }

  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.successGreen,
      textColor: Colors.white,
    );
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.alertRed,
      textColor: Colors.white,
    );
  }
}
