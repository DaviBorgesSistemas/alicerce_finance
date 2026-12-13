import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ícone de cada nome usado em `categories.icon`
/// (`docs/banco/categorias-padrao.json`).
const _categoryIcons = <String, IconData>{
  'beach': LucideIcons.umbrella,
  'box': LucideIcons.box,
  'briefcase': LucideIcons.briefcase,
  'building': LucideIcons.building2,
  'burger': LucideIcons.hamburger,
  'car': LucideIcons.car,
  'card': LucideIcons.creditCard,
  'cart': LucideIcons.shoppingCart,
  'church': LucideIcons.church,
  'dumbbell': LucideIcons.dumbbell,
  'gift': LucideIcons.gift,
  'grad': LucideIcons.graduationCap,
  'handCoin': LucideIcons.handCoins,
  'handHeart': LucideIcons.handHeart,
  'hanger': LucideIcons.shirt,
  'heart': LucideIcons.heart,
  'house': LucideIcons.house,
  'landmark': LucideIcons.landmark,
  'laptop': LucideIcons.laptop,
  'masks': LucideIcons.drama,
  'megaphone': LucideIcons.megaphone,
  'money': LucideIcons.banknote,
  'moneyBag': LucideIcons.piggyBank,
  'monitor': LucideIcons.monitor,
  'paperclip': LucideIcons.paperclip,
  'paw': LucideIcons.pawPrint,
  'plane': LucideIcons.plane,
  'receipt': LucideIcons.receipt,
  'scale': LucideIcons.scale,
  'scissors': LucideIcons.scissors,
  'shieldCheck': LucideIcons.shieldCheck,
  'shirt': LucideIcons.shirt,
  'stethoscope': LucideIcons.stethoscope,
  'transfer': LucideIcons.arrowLeftRight,
  'trending': LucideIcons.trendingUp,
  'tv': LucideIcons.tv,
  'userTie': LucideIcons.briefcaseBusiness,
  'users': LucideIcons.users,
  'utensils': LucideIcons.utensils,
  'walk': LucideIcons.footprints,
};

/// Ícone da categoria; nome desconhecido vira uma caixa.
IconData categoryIcon(String name) => _categoryIcons[name] ?? LucideIcons.box;
