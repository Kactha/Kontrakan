import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../theme/app_theme.dart';
import 'smart_image.dart';
import 'status_badge.dart';

class KontrakanCard extends StatelessWidget {
  final KontrakanModel kontrakan;
  final VoidCallback onTap;
  final VoidCallback? onBookmarkToggle;
  final bool isBookmarked;

  const KontrakanCard({
    super.key,
    required this.kontrakan,
    required this.onTap,
    this.onBookmarkToggle,
    this.isBookmarked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean Image Container (No dark gradient overlays)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: SmartImage(
                        source: kontrakan.imageUrls.isNotEmpty
                            ? kontrakan.imageUrls.first
                            : '',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),

                  // Top Left: Status Badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: StatusBadge(
                      status: kontrakan.status,
                      isCompact: true,
                    ),
                  ),

                  // Top Right: Bookmark Button (Clean Airbnb-style white button with border)
                  if (onBookmarkToggle != null)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: InkWell(
                        onTap: onBookmarkToggle,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.border, width: 1),
                          ),
                          child: Icon(
                            isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                            color: isBookmarked ? AppTheme.primary : AppTheme.textSecondary,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // Content Section (Consistent 16px padding)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card Title / Room Name: 16px, FontWeight.w600, Slate-900
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            kontrakan.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                              height: 1.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Star Rating Minimalist
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 4),
                            Text(
                              kontrakan.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Label / Address / Gang Name: 12-13px, FontWeight.w400, #64748B
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            kontrakan.gangName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          kontrakan.distanceToCampus.split('(').first.trim(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Clean Functional Chips (Petak Type, Air, Flood-free)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _infoTag(switch (kontrakan.petakType) {
                          PetakType.tigaSekat => '3 Sekat',
                          PetakType.duaSekat => '2 Sekat',
                          PetakType.paviliun => 'Paviliun',
                          PetakType.kamarMandiLuar => 'KM Luar',
                        }),
                        _infoTag('Air Jernih'),
                        if (kontrakan.isFloodFree) _infoTag('Bebas Banjir'),
                        if (kontrakan.isOperKontrak)
                          _highlightTag('Oper Sewa', const Color(0xFFD97706)),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(height: 1, color: AppTheme.border),
                    const SizedBox(height: 12),

                    // Price Section & All-in Estimate
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Harga Sewa',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: AppTheme.formatRupiah(kontrakan.monthlyPrice),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' / bln',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Clean subtle All-in badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.border, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Est. All-in',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              Text(
                                '${AppTheme.formatRupiah(kontrakan.totalEstimatedMonthly)}/bln',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _highlightTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color == AppTheme.primary ? AppTheme.statusGreenBg : AppTheme.statusAmberBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color == AppTheme.primary ? AppTheme.statusGreenBorder : AppTheme.statusAmberBorder,
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color == AppTheme.primary ? AppTheme.statusGreenText : AppTheme.statusAmberText,
        ),
      ),
    );
  }
}
