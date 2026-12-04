import 'package:casseb_phone/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final scheme = buildAppTheme().colorScheme;

  test('principal e sobre-principal têm contraste mínimo de 4,5:1', () {
    expect(
      contrast(scheme.primary, scheme.onPrimary),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('superfície e sobre-superfície têm contraste mínimo de 4,5:1', () {
    expect(
      contrast(scheme.surface, scheme.onSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('erro e sobre-erro têm contraste mínimo de 4,5:1', () {
    expect(contrast(scheme.error, scheme.onError), greaterThanOrEqualTo(4.5));
  });

  test('destaque e sobre-destaque têm contraste mínimo de 4,5:1', () {
    expect(
      contrast(scheme.secondary, scheme.onSecondary),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('textos coloridos são legíveis sobre fundo e superfície', () {
    for (final text in [
      AppColors.onSurface,
      AppColors.muted,
      AppColors.primary,
      AppColors.error,
      AppColors.alert,
      AppColors.online,
    ]) {
      expect(contrast(text, AppColors.background), greaterThanOrEqualTo(4.5));
      expect(contrast(text, AppColors.surface), greaterThanOrEqualTo(4.5));
    }
  });

  test('iniciais brancas são legíveis em todas as cores de avatar', () {
    for (final color in AppColors.avatars) {
      expect(contrast(color, AppColors.onAvatar), greaterThanOrEqualTo(4.5));
    }
  });

  test('a cor do avatar é estável para o mesmo uid', () {
    expect(AppColors.avatarFor('abc'), AppColors.avatarFor('abc'));
    expect(AppColors.avatars.contains(AppColors.avatarFor('xyz')), isTrue);
  });

  test('o tema é claro e usa as fontes do jogo', () {
    final theme = buildAppTheme();
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.textTheme.titleLarge?.fontFamily, titleFont);
    expect(theme.textTheme.bodyMedium?.fontFamily, bodyFont);
  });
}
