import '../core/models/ujian_item.dart';
import '../core/network/network_status.dart';
import '../core/providers/portal_provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/amikom_background.dart';
import '../core/widgets/empty_state_view.dart';
import '../core/widgets/shimmer_loading.dart';
import '../core/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Halaman jadwal ujian (UTS & UAS) — endpoint terverifikasi
/// `GET /akademik/get_jadwal?mod=uts|uas` (JSON).
class UjianScreen extends ConsumerStatefulWidget {
  const UjianScreen({super.key});

  @override
  ConsumerState<UjianScreen> createState() => _UjianScreenState();
}

class _UjianScreenState extends ConsumerState<UjianScreen> {
  bool _isUts = true;

  String get _jenis => _isUts ? 'uts' : 'uas';

  @override
  void initState() {
    super.initState();
    // Muat UTS & UAS sekali saat halaman dibuka (cache menghindari fetch duplikat).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!ref.read(ujianUtsProvider).hasValue) {
        ref.read(ujianUtsProvider.notifier).fetch();
      }
      if (!ref.read(ujianUasProvider).hasValue) {
        ref.read(ujianUasProvider.notifier).fetch();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stateAsync = _isUts
        ? ref.watch(ujianUtsProvider)
        : ref.watch(ujianUasProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(LucideIcons.pencil,
                  size: 17, color: AppColors.neutral0),
            ),
            const SizedBox(width: 10),
            Text(
              'Jadwal Ujian',
              style: AppTextStyles.titleMedium(isDark)
                  .copyWith(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 20),
            tooltip: 'Segarkan jadwal',
            onPressed: _refresh,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AmikomBackground(
        child: Column(
          children: [
            // Selector jenis ujian
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    width: 1,
                  ),
                ),
              ),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                      value: true,
                      label: Text('UTS'),
                      icon: Icon(LucideIcons.pencil, size: 16)),
                  ButtonSegment(
                      value: false,
                      label: Text('UAS'),
                      icon: Icon(LucideIcons.bookOpenCheck, size: 16)),
                ],
                selected: {_isUts},
                onSelectionChanged: (sel) {
                  HapticFeedback.selectionClick();
                  setState(() => _isUts = sel.first);
                },
                style: ButtonStyle(
                  textStyle:
                      WidgetStatePropertyAll(TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.amikomPurple,
                onRefresh: _refresh,
                child: stateAsync.when(
                  data: (items) => items.isEmpty
                      ? EmptyStateView(
                          title: 'Belum Ada Jadwal',
                          description: 'Jadwal ujian ${_isUts ? 'UTS' : 'UAS'} '
                              'belum diumumkan oleh portal kampus.',
                          icon: LucideIcons.calendarX,
                          actionLabel: 'Cek Ulang',
                          onAction: _refresh,
                        )
                      : _buildList(items, isDark),
                  loading: () => ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    itemCount: 4,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, _) => const ShimmerSkeleton(
                      width: double.infinity,
                      height: 120,
                      borderRadius: 16,
                    ),
                  ),
                  error: (err, _) => EmptyStateView(
                    title: 'Gagal Memuat Jadwal Ujian',
                    description: 'Tidak dapat mengambil jadwal dari portal kampus.',
                    icon: LucideIcons.alertTriangle,
                    actionLabel: 'Coba Lagi',
                    onAction: _refresh,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    HapticFeedback.lightImpact();
    if (!ensureOnline(context, ref,
        message: 'Gagal memperbarui jadwal ujian: Perangkat sedang offline.')) {
      return;
    }
    final notifier = _isUts
        ? ref.read(ujianUtsProvider.notifier)
        : ref.read(ujianUasProvider.notifier);
    await notifier.fetch();
  }

  Widget _buildList(List<UjianItem> items, bool isDark) {
    final sorted = [...items]..sort((a, b) {
      final cmp = (a.tanggalDate ?? DateTime(1970)).compareTo(b.tanggalDate ?? DateTime(1970));
      return cmp != 0 ? cmp : a.jamMulai.compareTo(b.jamMulai);
    });
    final now = DateTime.now();
    final todayCount = sorted.where((e) => !e.isPast(now) &&
            e.tanggalDate?.day == now.day &&
            e.tanggalDate?.month == now.month &&
            e.tanggalDate?.year == now.year)
        .length;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: sorted.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildSummaryBanner(sorted, todayCount, isDark);
        }
        final item = sorted[index - 1];
        final isToday = item.tanggalDate != null &&
            item.tanggalDate!.day == now.day &&
            item.tanggalDate!.month == now.month &&
            item.tanggalDate!.year == now.year;
        final isPast = item.isPast(now);
        return _buildUjianCard(item, isToday, isPast, isDark);
      },
    );
  }

  Widget _buildSummaryBanner(
      List<UjianItem> sorted, int todayCount, bool isDark) {
    final next = sorted.where((e) => !e.isPast(DateTime.now())).toList();
    final nextDate = next.isNotEmpty
        ? next.first.tanggalDate
        : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(LucideIcons.calendarClock, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _jenis.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  todayCount > 0
                      ? '$todayCount ujian hari ini • ${sorted.length} total'
                      : nextDate != null
                          ? 'Ujian terdekat ${DateFormat('EEE, d MMM yyyy').format(nextDate)} • ${sorted.length} total'
                          : '${sorted.length} ujian terjadwal',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUjianCard(
      UjianItem item, bool isToday, bool isPast, bool isDark) {
    final accent = isPast
        ? (isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary)
        : isToday
            ? AppColors.amikomGold
            : AppColors.amikomPurple;

    return Opacity(
      opacity: isPast ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isToday
                ? AppColors.amikomGold
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isToday ? 1.5 : 1,
          ),
          boxShadow: isToday
              ? [
                  BoxShadow(
                    color: AppColors.amikomGold.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      label: isToday
                          ? 'HARI INI'
                          : (item.hari.isNotEmpty ? item.hari.toUpperCase() : 'UTS/UAS'),
                      variant: isToday ? BadgeVariant.gold : BadgeVariant.primary,
                    ),
                    if (item.tanggalDate != null) ...[
                      const SizedBox(width: 6),
                      StatusBadge(
                        label: DateFormat('d MMM yyyy').format(item.tanggalDate!),
                        variant: BadgeVariant.neutral,
                        icon: LucideIcons.calendarDays,
                      ),
                    ],
                  ],
                ),
                StatusBadge(
                  label: item.jam,
                  variant: BadgeVariant.neutral,
                  icon: LucideIcons.clock,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.namaMk,
              style: AppTextStyles.titleMedium(isDark).copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${item.kodeMk}${item.noKursi > 0 ? '  •  Kursi ${item.noKursi}' : ''}',
              style: AppTextStyles.bodySmall(isDark),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceSubtle
                    : AppColors.lightSurfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.mapPin,
                    size: 14,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.ruang.isNotEmpty ? item.ruang : 'Menunggu Penetapan Ruangan',
                      style: AppTextStyles.bodySmall(isDark).copyWith(
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
