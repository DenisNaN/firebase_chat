import 'package:flutter/material.dart';

class HeartPinButton extends StatefulWidget {
  final bool isPinned;
  final ValueChanged<bool> onToggle;

  const HeartPinButton({
    super.key,
    required this.isPinned,
    required this.onToggle,
  });

  @override
  State<HeartPinButton> createState() => _HeartPinButtonState();
}

class _HeartPinButtonState extends State<HeartPinButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.isPinned ? 1.0 : 0.0,
    );

    // Анимация масштабирования: от 0.85 (небольшое) до 1.25 с пружинным отскоком к 1.15
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.85, end: 1.95)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 80,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.95, end: 1.35)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40,
      ),
    ]).animate(_controller);

    // Плавный переход цвета: от серого до ярко-красного
    _colorAnimation = ColorTween(
      begin: const Color(0xFF9E9E9E),
      end: const Color(0xFFE53935),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didUpdateWidget(covariant HeartPinButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPinned != oldWidget.isPinned) {
      if (widget.isPinned) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // В HeartPinButton:
  void _handleTap() async {
    final nextState = !widget.isPinned;

    // 1. Мгновенно запускаем локальную анимацию сердечка
    if (nextState) {
      _controller.forward();
    } else {
      _controller.reverse();
    }

    // 2. Даем сердечку вырасти и налиться цветом на глазах у пользователя
    await Future.delayed(const Duration(milliseconds: 280));

    // 3. Передаем наверх — теперь начинается плавное перемещение плитки
    widget.onToggle(nextState);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Icon(
                widget.isPinned ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: _colorAnimation.value,
                size: 20,
              ),
            );
          },
        ),
      ),
    );
  }
}