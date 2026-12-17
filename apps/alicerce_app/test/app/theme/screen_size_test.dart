import 'package:alicerce_app/app/theme/screen_size.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScreenSize.ofWidth', () {
    test('abaixo de 768 é celular', () {
      expect(ScreenSize.ofWidth(360), ScreenSize.mobile);
      expect(ScreenSize.ofWidth(767.9), ScreenSize.mobile);
    });

    test('de 768 a 1279 é tablet', () {
      expect(ScreenSize.ofWidth(768), ScreenSize.tablet);
      expect(ScreenSize.ofWidth(1279.9), ScreenSize.tablet);
    });

    test('a partir de 1280 é desktop', () {
      expect(ScreenSize.ofWidth(1280), ScreenSize.desktop);
      expect(ScreenSize.ofWidth(1920), ScreenSize.desktop);
    });
  });

  test('a margem lateral cresce com a tela', () {
    expect(ScreenSize.mobile.pagePadding, 16);
    expect(ScreenSize.tablet.pagePadding, 24);
    expect(ScreenSize.desktop.pagePadding, 32);
  });
}
