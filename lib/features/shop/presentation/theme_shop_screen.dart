import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/persistence_service.dart';
import '../../../core/utils/ad_ui_helpers.dart';
import '../domain/item_theme_model.dart';
import 'selected_theme_notifier.dart';

/// صفحة "متجر الثيمات": تعرض كل الثيمات المتاحة بالمشروع.
///
/// الضغط على أي بطاقة يستدعي دائماً نفس الدالة الموحّدة
/// [SelectedThemeNotifier.activateAndSelect]:
/// - ثيم مملوك حالياً → يُفعَّل فوراً بدون إعلان (يملكه أصلاً).
/// - ثيم مقفل → يُطلب إعلان أولاً، وعند النجاح يُفتح ويُفعَّل معاً.
///
/// هذه نفس الدالة بالضبط التي يستخدمها زر "تبديل الثيم العشوائي" أثناء
/// اللعب — القاعدة (لا تجديد مدة لثيم مفتوح أصلاً) مضمونة مركزياً في
/// مكان واحد فقط بدل تكرارها.
class ThemeShopScreen extends ConsumerStatefulWidget {
  const ThemeShopScreen({super.key});

  @override
  ConsumerState<ThemeShopScreen> createState() => _ThemeShopScreenState();
}

class _ThemeShopScreenState extends ConsumerState<ThemeShopScreen> {
  // نحدّث الشاشة كل دقيقة عشان العدّاد التنازلي لأي ثيم مفتوح يبقى
  // صحيحاً لعين اللاعب حتى لو ترك الشاشة مفتوحة لفترة طويلة.
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  void _onThemeTap(ItemThemeModel theme, bool isUnlocked) {
    if (isUnlocked) {
      // مملوك بالفعل: تفعيل فوري بدون أي إعلان أو تأخير.
      ref.read(selectedThemeProvider.notifier).activateAndSelect(theme);
      setState(() {}); // لتحديث علامة "الثيم الحالي" في الواجهة فوراً
      return;
    }

    // مقفل: يجب مشاهدة إعلان أولاً.
    claimRewardOrShowAd(
      ref,
      context,
      isMounted: () => mounted,
      onReward: () {
        ref.read(selectedThemeProvider.notifier).activateAndSelect(theme);
        setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final persistence = ref.watch(persistenceServiceProvider);
    final currentTheme = ref.watch(selectedThemeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('متجر الثيمات')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: availableThemes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final theme = availableThemes[index];
          final isUnlocked = persistence.isThemeUnlocked(theme.id);
          final remaining = persistence.remainingUnlockTime(theme.id);
          final isCurrent = theme.id == currentTheme.id;

          return _ThemeShopCard(
            theme: theme,
            isUnlocked: isUnlocked,
            isPermanent: theme.id == PersistenceService.defaultThemeId,
            isCurrent: isCurrent,
            remaining: remaining,
            onTap: () => _onThemeTap(theme, isUnlocked),
          );
        },
      ),
    );
  }
}

class _ThemeShopCard extends StatelessWidget {
  final ItemThemeModel theme;
  final bool isUnlocked;
  final bool isPermanent;
  final bool isCurrent;
  final Duration? remaining;
  final VoidCallback onTap;

  const _ThemeShopCard({
    required this.theme,
    required this.isUnlocked,
    required this.isPermanent,
    required this.isCurrent,
    required this.remaining,
    required this.onTap,
  });

  String get _statusText {
    if (isPermanent) return 'مملوك دائماً';
    if (isUnlocked && remaining != null) {
      final hours = remaining!.inHours;
      if (hours >= 24) return 'متبقي ${remaining!.inDays} يوم';
      return 'متبقي $hours ساعة';
    }
    return 'مقفل';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isCurrent
            ? const BorderSide(color: Colors.amber, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  theme.bgPath,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          theme.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _statusText,
                      style: TextStyle(
                        color: isUnlocked ? Colors.green : Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isUnlocked)
                ElevatedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.play_circle_outline, size: 18),
                  label: const Text('فتح'),
                )
              else if (!isCurrent)
                OutlinedButton(
                  onPressed: onTap,
                  child: const Text('استخدام'),
                )
              else
                const Icon(Icons.check_circle, color: Colors.green),
            ],
          ),
        ),
      ),
    );
  }
}