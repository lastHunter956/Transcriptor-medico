import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:shimmer/shimmer.dart';

import '../config/theme.dart';

/// Indicador de carga simple
class LoadingIndicator extends StatelessWidget {
  final double size;
  final Color? color;

  const LoadingIndicator({
    super.key,
    this.size = 40,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SpinKitFadingCircle(
      color: color ?? AppColors.primary,
      size: size,
    );
  }
}

/// Overlay de carga con mensaje y progreso
class LoadingOverlay extends StatelessWidget {
  final String message;
  final double? progress;
  final bool showProgress;

  const LoadingOverlay({
    super.key,
    required this.message,
    this.progress,
    this.showProgress = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Spinner personalizado
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
              boxShadow: AppShadows.cardShadowMedium,
            ),
            child: Center(
              child: SpinKitPulsingGrid(
                color: AppColors.primary,
                size: 40,
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.paddingXL),

          // Mensaje animado
          AnimatedSwitcher(
            duration: AppAnimations.normal,
            child: Text(
              message,
              key: ValueKey(message),
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // Barra de progreso
          if (showProgress && progress != null) ...[
            const SizedBox(height: AppDimensions.paddingXL),
            SizedBox(
              width: 200,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.borderLight,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingS),
                  Text(
                    '${(progress! * 100).toInt()}%',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shimmer loading para cards
class ShimmerCard extends StatelessWidget {
  final double height;
  final double? width;
  final EdgeInsetsGeometry? margin;

  const ShimmerCard({
    super.key,
    this.height = 100,
    this.width,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:
          margin ?? const EdgeInsets.only(bottom: AppDimensions.cardSpacing),
      child: Shimmer.fromColors(
        baseColor: AppColors.chipBackground,
        highlightColor: AppColors.cardBg,
        child: Container(
          width: width ?? double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.chipBackground,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
          ),
        ),
      ),
    );
  }
}

/// Shimmer loading para texto
class ShimmerText extends StatelessWidget {
  final double width;
  final double height;

  const ShimmerText({
    super.key,
    this.width = 150,
    this.height = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.chipBackground,
      highlightColor: AppColors.cardBg,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.chipBackground,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

/// Lista de shimmer cards
class ShimmerList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const ShimmerList({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 80,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.screenMargin),
      itemCount: itemCount,
      itemBuilder: (context, index) => ShimmerCard(height: itemHeight),
    );
  }
}

/// Loading dialog modal
class LoadingDialog extends StatelessWidget {
  final String message;

  const LoadingDialog({
    super.key,
    this.message = 'Cargando...',
  });

  static Future<void> show(BuildContext context,
      {String message = 'Cargando...'}) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LoadingDialog(message: message),
    );
  }

  static void hide(BuildContext context) {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.paddingXL),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
            boxShadow: AppShadows.cardShadowMedium,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoadingIndicator(),
              const SizedBox(height: AppDimensions.paddingM),
              Text(
                message,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pantalla de carga a pantalla completa
class FullScreenLoader extends StatelessWidget {
  final String? message;
  final bool showLogo;

  const FullScreenLoader({
    super.key,
    this.message,
    this.showLogo = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLogo) ...[
              Icon(
                Icons.medical_services_outlined,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppDimensions.paddingXL),
            ],
            const LoadingIndicator(size: 50),
            if (message != null) ...[
              const SizedBox(height: AppDimensions.paddingL),
              Text(
                message!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Indicador de progreso circular con porcentaje
class ProgressCircle extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final bool showPercentage;

  const ProgressCircle({
    super.key,
    required this.progress,
    this.size = 60,
    this.strokeWidth = 4,
    this.color,
    this.showPercentage = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: strokeWidth,
            backgroundColor: AppColors.borderLight,
            valueColor:
                AlwaysStoppedAnimation<Color>(color ?? AppColors.primary),
          ),
          if (showPercentage)
            Text(
              '${(progress * 100).toInt()}%',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

/// Skeleton loader para contenido
class SkeletonLoader extends StatelessWidget {
  final Widget child;
  final bool isLoading;

  const SkeletonLoader({
    super.key,
    required this.child,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) return child;

    return Shimmer.fromColors(
      baseColor: AppColors.chipBackground,
      highlightColor: AppColors.cardBg,
      child: child,
    );
  }
}
