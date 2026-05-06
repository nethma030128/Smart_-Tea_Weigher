import 'package:flutter/material.dart';
import '../themes/app_theme.dart';

class AppButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final ButtonStyle? style;
  final LinearGradient? gradient;
  final bool animateOnPress;

  const AppButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.gradient,
    this.animateOnPress = true,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppTheme.fastAnimation,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handlePress() {
    if (widget.animateOnPress) {
      _animationController.forward().then((_) {
        _animationController.reverse();
      });
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveGradient = widget.gradient ?? AppTheme.accentGradient;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onPressed != null ? _handlePress : null,
        splashColor: Colors.white.withValues(alpha: 0.2),
        highlightColor: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.cornerRadiusPill),
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                decoration: BoxDecoration(
                  gradient: effectiveGradient,
                  borderRadius: BorderRadius.circular(AppTheme.cornerRadiusPill),
                  boxShadow: [AppTheme.softShadow],
                ),
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                child: Center(
                  child: DefaultTextStyle(
                    style: AppTheme.buttonText,
                    child: widget.child,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
