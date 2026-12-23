import 'package:flutter/material.dart';

const bg = Color(0xFF121317);
const card = Color(0xFF1C2027);
const accent = Color(0xFF6FD0F0);
const onAccent = Color(0xFF0B1A22);
const textMain = Color(0xFFE4F2F6);
const textMuted = Color(0xA6E4F2F6);
const textFaint = Color(0x8CE4F2F6);
const danger = Color(0xFFFF9B9B);
const menuBg = Color(0xFF232932);

const moneyIn = Color(0xFF6FE0C5);
const moneyOut = Color(0xFFFF9B9B);
const moneyInTint = Color(0xFF16282A);
const moneyOutTint = Color(0xFF2A1F24);
const moveTint = Color(0xFF172630);
const accentDark = Color(0xFF46B3D8);
const statusFinished = Color(0xFFF5CF6A);
const statusFinishedTint = Color(0xFF2B2616);

class NoteColor {
  final String name;
  final Color color;
  final Color tint;
  const NoteColor(this.name, this.color, this.tint);
}

const noteColors = [
  NoteColor('Biru es', Color(0xFF6FD0F0), Color(0xFF172630)),
  NoteColor('Mint', Color(0xFF6FE0C5), Color(0xFF16282A)),
  NoteColor('Lavender', Color(0xFFA99BFF), Color(0xFF211F36)),
];

const noteLabels = ['Kerja', 'Pribadi'];
