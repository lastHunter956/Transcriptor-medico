import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/theme.dart';
import '../config/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'home_screen.dart';

class LimitReachedScreen extends StatelessWidget {
  final String message;
  final String? userId;

  const LimitReachedScreen({
    super.key,
    this.message = 'Has alcanzado el límite de informes gratuitos.',
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    // Extraer números del mensaje si es posible (ej: "15/15")
    String usageText = '';
    final RegExp regExp = RegExp(r'\(\d+/\d+\)');
    final match = regExp.firstMatch(message);
    if (match != null) {
      usageText = match.group(0) ?? '';
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenMargin,
            vertical: Spacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: Spacing.xxl),
              
              // 1. Icono Premium Animado (usando colores del tema)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: child,
                  );
                },
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient, // Gradiente oficial naranja
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.primaryGlow,
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              ),

              const SizedBox(height: Spacing.xxxl),

              // 2. Tarjeta principal de información
              CustomCard(
                padding: const EdgeInsets.all(AppDimensions.paddingXL),
                child: Column(
                  children: [
                    Text(
                      'Plan Gratuito Completado',
                      style: AppTextStyles.heading2,
                      textAlign: TextAlign.center,
                    ),
                    
                    const SizedBox(height: Spacing.md),

                    if (usageText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.md,
                          vertical: Spacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        ),
                        child: Text(
                          'Uso completado: $usageText',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: Spacing.lg),

                    Text(
                      'Has aprovechado al máximo tus informes gratuitos de prueba. Esperamos que MediScribe haya agilizado tu práctica médica.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: Spacing.xxl),

              // 3. Sección de beneficios/upsell
              Column(
                children: [
                   _buildBenefitItem(
                    icon: Icons.check_circle_outline_rounded,
                    text: 'Generación ilimitada de informes médicos',
                  ),
                  const SizedBox(height: Spacing.md),
                  _buildBenefitItem(
                    icon: Icons.check_circle_outline_rounded,
                    text: 'Soporte prioritario y nuevas funciones',
                  ),
                  const SizedBox(height: Spacing.md),
                   _buildBenefitItem(
                    icon: Icons.check_circle_outline_rounded,
                    text: 'Acceso a modelos de IA más avanzados',
                  ),
                ],
              ),

              const SizedBox(height: Spacing.xxxl),

              // 4. Botón de Acción Principal (Contactar)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  boxShadow: AppShadows.buttonGlow,
                ),
                child: ElevatedButton(
                  onPressed: _contactSupport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded),
                      const SizedBox(width: Spacing.sm),
                      Text(
                        'Contactar para Acceso Ilimitado',
                        style: AppTextStyles.button,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: Spacing.lg),

              // Botón Volver
              TextButton(
                onPressed: () => _navigateToHome(context),
                child: Text(
                  'Volver al inicio',
                  style: AppTextStyles.button.copyWith(
                    color: AppColors.textTertiary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitItem({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.success, size: 20),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _contactSupport() async {
    HapticFeedback.lightImpact();
    // Número de WhatsApp proporcionado por el usuario
    final Uri whatsappUrl = Uri.parse('https://wa.me/573116797664');
    
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        // Fallback si no puede abrir la app
        await launchUrl(whatsappUrl);
      }
    } catch (e) {
      debugPrint('Error al abrir WhatsApp: $e');
    }
  }

  void _navigateToHome(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }
}
