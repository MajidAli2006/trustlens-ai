import 'package:flutter/material.dart';

/// Raw colour palette for TrustLens AI.
///
/// These are the primitive swatches only. Features never reference them
/// directly — they read semantic colours from the [TrustColors] theme
/// extension, which maps these primitives to roles per brightness.
abstract final class DsColors {
  // Deep navy — primary brand family.
  static const navy900 = Color(0xFF0A1628);
  static const navy800 = Color(0xFF0F2038);
  static const navy700 = Color(0xFF16304F);
  static const navy600 = Color(0xFF1E3E66);
  static const navy500 = Color(0xFF2B5488);
  static const navy100 = Color(0xFFD7E2F0);
  static const navy50 = Color(0xFFEDF2F9);

  // Teal — accent family.
  static const teal600 = Color(0xFF0E7C86);
  static const teal500 = Color(0xFF13A1AD);
  static const teal400 = Color(0xFF34C0CB);
  static const teal100 = Color(0xFFCFF0F2);

  // Neutrals.
  static const white = Color(0xFFFFFFFF);
  static const neutral50 = Color(0xFFF7F9FC);
  static const neutral100 = Color(0xFFEDF1F7);
  static const neutral200 = Color(0xFFDCE3ED);
  static const neutral300 = Color(0xFFC2CCDA);
  static const neutral400 = Color(0xFF94A2B8);
  static const neutral500 = Color(0xFF647489);
  static const neutral600 = Color(0xFF47566B);
  static const neutral700 = Color(0xFF32404F);
  static const neutral800 = Color(0xFF1E2833);
  static const neutral900 = Color(0xFF121A22);

  // Semantic risk primitives.
  static const green600 = Color(0xFF1F7A4D);
  static const green500 = Color(0xFF27A866);
  static const green100 = Color(0xFFD6F0E1);

  static const amber600 = Color(0xFFB7791F);
  static const amber500 = Color(0xFFE0A100);
  static const amber100 = Color(0xFFFBEFCB);

  static const orange600 = Color(0xFFC2541B);
  static const orange500 = Color(0xFFE06A24);

  static const red600 = Color(0xFFB3261E);
  static const red500 = Color(0xFFD93A32);
  static const red100 = Color(0xFFF9D9D7);

  static const slate500 = Color(0xFF5B6B7E);
  static const slate100 = Color(0xFFE2E8F0);
}
