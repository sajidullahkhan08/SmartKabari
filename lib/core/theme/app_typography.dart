import 'package:flutter/material.dart';

abstract final class AppTypography {
  static TextStyle get display => const TextStyle(
      fontFamily: 'Fraunces', fontSize: 38, fontWeight: FontWeight.w700);
  static TextStyle get h1 => const TextStyle(
      fontFamily: 'Fraunces', fontSize: 28, fontWeight: FontWeight.w700);
  static TextStyle get h2 => const TextStyle(
      fontFamily: 'Fraunces', fontSize: 22, fontWeight: FontWeight.w600);
  static TextStyle get title => const TextStyle(
      fontFamily: 'InterTight', fontSize: 18, fontWeight: FontWeight.w700);
  static TextStyle get body =>
      const TextStyle(fontFamily: 'InterTight', fontSize: 16);
  static TextStyle get bodyStrong => body.copyWith(fontWeight: FontWeight.w700);
  static TextStyle get label => const TextStyle(
      fontFamily: 'InterTight', fontSize: 14, fontWeight: FontWeight.w700);
  static TextStyle get caption =>
      const TextStyle(fontFamily: 'InterTight', fontSize: 12);
  static TextStyle get moneyXl => const TextStyle(
      fontFamily: 'IBMPlexMono', fontSize: 32, fontWeight: FontWeight.w500);
  static TextStyle get money => const TextStyle(
      fontFamily: 'IBMPlexMono', fontSize: 16, fontWeight: FontWeight.w500);
}
