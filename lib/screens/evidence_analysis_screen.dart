// SAME IMPORTS (NO CHANGE)
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_shell.dart';
import '../theme/cyber_theme.dart';
import '../widgets/cyber_widgets.dart';
import '../models/evidence.dart';
import '../state/case_engine_provider.dart';
import 'mini_game.dart';

class EvidenceAnalysisScreen extends StatefulWidget {
  final String panelId;
  final String itemId;

  const EvidenceAnalysisScreen({
    super.key,
    required this.panelId,
    required this.itemId,
  });

  @override
  State<EvidenceAnalysisScreen> createState() =>
      _EvidenceAnalysisScreenState();
}

class _EvidenceAnalysisScreenState extends State<EvidenceAnalysisScreen> {

  void _handleAddEvidence(BuildContext context) {
    final engine = CaseEngineProvider.read(context);
    engine.collectEvidence(widget.panelId, widget.itemId);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle, color: CyberColors.textOnNeon),
        const SizedBox(width: 10),
        Text('Evidence added to collection',
            style: GoogleFonts.shareTechMono(
                color: CyberColors.textOnNeon,
                fontWeight: FontWeight.bold)),
      ]),
      backgroundColor: CyberColors.neonGreen,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: CyberRadius.medium),
      duration: const Duration(seconds: 2),
    ));
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'chat': return Icons.chat_bubble_outline;
      case 'files': return Icons.folder_outlined;
      case 'meta': return Icons.data_object;
      case 'ip': return Icons.wifi;
      default: return Icons.search;
    }
  }

  String _titleForType(String type) {
    switch (type) {
      case 'chat': return 'Chat Logs';
      case 'files': return 'File System';
      case 'meta': return 'Metadata Extract';
      case 'ip': return 'IP Traces';
      default: return 'Evidence';
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = CaseEngineProvider.of(context);
    final panel  = engine.caseFile.panelById(widget.panelId);
    if (panel == null) return const SizedBox();

    final visibleItems = engine.visibleItemsForPanel(widget.panelId);

    EvidenceItem? item;
    try {
      item = visibleItems.firstWhere((i) => i.id == widget.itemId);
    } catch (_) { item = null; }

    final isAlreadyCollected = engine.isEvidenceCollected(widget.itemId);
    final minigame = panel.minigame;
    final isMinigameSolved = minigame != null && engine.isMinigameSolved(minigame.id);

    return AppShell(
      title: 'Evidence Analysis',
      showBack: true,
      showBottomNav: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        child: Column(
          children: [

            _TypeHeader(
              title: _titleForType(panel.evidenceType),
              icon: _iconForType(panel.evidenceType),
              selectedLabel: item?.label,
              caseNumber: engine.caseFile.caseNumber,
            ),

            const SizedBox(height: 16),

            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: CyberColors.neonCyan.withOpacity(0.4),
                ),
              ),
              child: item != null
                  ? _EvidenceContent(
                item: item,
                panel: panel,
                allItems: visibleItems,
              )
                  : const _EmptyContent(),
            ),

            const SizedBox(height: 20),

            if (minigame != null) ...[
              SizedBox(
                width: double.infinity,
                child: isMinigameSolved
                    ? _AlreadyUnlockedBanner(
                    message: minigame.successMessage ??
                        'Hidden clue unlocked.')
                    : _NeonButton(
                  text: minigame.title,
                  color: CyberColors.neonPurple,
                  icon: Icons.lock,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DecryptionMiniGameScreen(
                            panelId: widget.panelId),
                      ),
                    ).then((_) => setState(() {}));
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],

            SizedBox(
              width: double.infinity,
              child: isAlreadyCollected
                  ? const _AlreadyMarkedBanner()
                  : _NeonButton(
                text: 'Mark as Evidence',
                color: CyberColors.neonGreen,
                icon: Icons.add,
                onTap: () => _handleAddEvidence(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// HEADER
////////////////////////////////////////////////////////////

class _TypeHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? selectedLabel;
  final String caseNumber;

  const _TypeHeader({
    required this.title,
    required this.icon,
    this.selectedLabel,
    required this.caseNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CyberColors.neonPurple.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: CyberColors.neonPurple),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: CyberColors.neonPurple),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.orbitron(
                        color: CyberColors.neonPurple,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
                if (selectedLabel != null)
                  Text(selectedLabel!,
                      style: GoogleFonts.shareTechMono(
                          color: CyberColors.textPrimary,
                          fontSize: 12)),
              ],
            ),
          ),

          Text("Case #$caseNumber",
              style: GoogleFonts.shareTechMono(
                  color: CyberColors.textMuted, fontSize: 10))
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// 🔥 FIXED CHAT UI
////////////////////////////////////////////////////////////

class _ChatBubble extends StatelessWidget {
  final String sender;
  final String message;
  final Color color;
  final bool isSelected;
  final bool isSuspect;

  const _ChatBubble({
    required this.sender,
    required this.message,
    required this.color,
    required this.isSelected,
    required this.isSuspect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.15),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Center(
              child: Text(
                sender.isNotEmpty
                    ? sender.substring(0, 1).toUpperCase()
                    : '?',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? color.withOpacity(0.08)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: color.withOpacity(0.5))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Row(
                    children: [
                      Text(
                        sender,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      if (isSuspect) ...[
                        const SizedBox(width: 6),
                        _Tag("SUSPECT", CyberColors.neonRed),
                      ],

                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        _Tag("SELECTED", color),
                      ],
                    ],
                  ),

                  const SizedBox(height: 6),

                  Text(
                    message,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: GoogleFonts.shareTechMono(
                      color: CyberColors.textPrimary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;

  const _Tag(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: GoogleFonts.shareTechMono(
          color: color,
          fontSize: 9,
        ),
      ),
    );
  }
}
////////////////////////////////////////////////////////////
/// EVIDENCE CONTENT ROUTER (RESTORE)
////////////////////////////////////////////////////////////

class _EvidenceContent extends StatelessWidget {
  final EvidenceItem item;
  final EvidencePanel panel;
  final List<EvidenceItem> allItems;

  const _EvidenceContent({
    required this.item,
    required this.panel,
    required this.allItems,
  });

  @override
  Widget build(BuildContext context) {
    switch (panel.evidenceType) {
      case 'chat':
        return _ChatThread(item: item, allItems: allItems);
      case 'files':
        return _FileDocument(item: item);
      default:
        return _GenericDetail(item: item);
    }
  }
}

////////////////////////////////////////////////////////////
/// EMPTY CONTENT
////////////////////////////////////////////////////////////

class _EmptyContent extends StatelessWidget {
  const _EmptyContent();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Text(
          "No Evidence Selected",
          style: GoogleFonts.shareTechMono(
            color: CyberColors.textMuted,
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// CHAT THREAD
////////////////////////////////////////////////////////////

class _ChatThread extends StatelessWidget {
  final EvidenceItem item;
  final List<EvidenceItem> allItems;

  const _ChatThread({
    required this.item,
    required this.allItems,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: allItems.map((msg) {
          final isSelected = msg.id == item.id;
          final isSuspect = msg.isSuspectMessage;
          final color =
          isSuspect ? CyberColors.neonRed : CyberColors.neonCyan;

          return _ChatBubble(
            sender: msg.sender ?? "Unknown",
            message: msg.label,
            color: color,
            isSelected: isSelected,
            isSuspect: isSuspect,
          );
        }).toList(),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// GENERIC DETAIL
////////////////////////////////////////////////////////////

class _GenericDetail extends StatelessWidget {
  final EvidenceItem item;

  const _GenericDetail({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        item.detail,
        style: GoogleFonts.shareTechMono(
          color: CyberColors.textSecondary,
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// UNLOCKED BANNER
////////////////////////////////////////////////////////////

class _AlreadyUnlockedBanner extends StatelessWidget {
  final String message;

  const _AlreadyUnlockedBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: CyberColors.neonGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_open, color: CyberColors.neonGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.shareTechMono(
                color: CyberColors.neonGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// MARKED BANNER
////////////////////////////////////////////////////////////

class _AlreadyMarkedBanner extends StatelessWidget {
  const _AlreadyMarkedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: CyberColors.neonGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: CyberColors.neonGreen),
          const SizedBox(width: 10),
          Text(
            "Already Marked as Evidence",
            style: GoogleFonts.shareTechMono(
              color: CyberColors.neonGreen,
            ),
          ),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// BUTTON
////////////////////////////////////////////////////////////

class _NeonButton extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _NeonButton({
    required this.text,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color),
          color: color.withOpacity(0.1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Text(
              text,
              style: GoogleFonts.orbitron(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            )
          ],
        ),
      ),
    );
  }
}
////////////////////////////////////////////////////////////
/// FILE DOCUMENT (FIXED UI LIKE YOUR SCREENSHOT)
////////////////////////////////////////////////////////////

class _FileDocument extends StatelessWidget {
  final EvidenceItem item;

  const _FileDocument({required this.item});

  @override
  Widget build(BuildContext context) {
    final meta = item.metadata;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // 🔹 FILE HEADER (like screenshot)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            color: CyberColors.bgMid,
            border: Border(
              bottom: BorderSide(color: CyberColors.borderSubtle),
            ),
          ),
          child: Row(
            children: [

              // Icon box
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: CyberColors.neonPurple),
                ),
                child: const Icon(Icons.description,
                    color: CyberColors.neonPurple),
              ),

              const SizedBox(width: 12),

              // File name + meta
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      item.label,
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),

                    if (meta != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        "${meta.modifier} • ${meta.modifiedAt} • ${meta.size}",
                        style: GoogleFonts.shareTechMono(
                          color: CyberColors.neonAmber,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // 🔹 DOCUMENT BODY (like your UI)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: item.detail
                .split('\n')
                .where((line) => line.trim().isNotEmpty)
                .map((line) => Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: CyberColors.neonCyan.withOpacity(0.3),
                ),
                color: Colors.transparent,
              ),
              child: Text(
                line,
                style: GoogleFonts.shareTechMono(
                  color: CyberColors.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ))
                .toList(),
          ),
        ),
      ],
    );
  }
}