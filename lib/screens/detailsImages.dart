import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:etv/config/config.dart';
import 'package:etv/config/responsive.dart';

class DetailsImages extends StatefulWidget {
  const DetailsImages({
    super.key,
    this.imageUrl,
    required this.titre,
    required this.description,
  });

  final String? imageUrl;
  final String titre;
  final String description;

  @override
  State<DetailsImages> createState() => _DetailsImagesState();
}

class _DetailsImagesState extends State<DetailsImages> {
  final DraggableScrollableController _sheetCtrl =
      DraggableScrollableController();

  @override
  void dispose() {
    _sheetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Config.colors;
    final r = Responsive.ofContext(context);
    final double bottomPad = MediaQuery.of(context).padding.bottom;
    final double topPad = MediaQuery.of(context).padding.top;

    final bool hasImage =
        widget.imageUrl != null && widget.imageUrl!.isNotEmpty;

    if (!hasImage) {
      return _buildInfoPage(c, r, bottomPad, topPad);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Image plein écran avec zoom pinch ──────────────────────────
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 5.0,
                child: Image.network(
                  widget.imageUrl!,
                  fit: BoxFit.contain,
                  alignment: const Alignment(0, -0.4),
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: Colors.black,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: progress.expectedTotalBytes != null
                              ? progress.cumulativeBytesLoaded /
                                    progress.expectedTotalBytes!
                              : null,
                          color: c.homeButtonPrimary,
                          strokeWidth: 2,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stack) => Container(
                    color: Colors.black,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white24,
                          size: 56,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Image non disponible',
                          style: TextStyle(color: Colors.white38, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Gradient bas ──────────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 200,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),

            // ── Panneau glissable ─────────────────────────────────────────
            DraggableScrollableSheet(
              controller: _sheetCtrl,
              initialChildSize: 0.35,
              minChildSize: 0.18,
              maxChildSize: 0.62,
              snap: true,
              snapSizes: const [0.18, 0.62],
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: c.homeCardBackground,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    children: [
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 12, bottom: 16),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: c.homeTextPrimary.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: r.w(0.06)),
                        child: Text(
                          widget.titre,
                          style: TextStyle(
                            fontFamily: 'Lobster',
                            fontSize: r.sp(22.5),
                            color: c.homeButtonPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        height: 1,
                        thickness: 0.8,
                        indent: r.w(0.06),
                        endIndent: r.w(0.06),
                        color: c.homeTextPrimary.withValues(alpha: 0.10),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          r.w(0.06),
                          0,
                          r.w(0.06),
                          bottomPad + 32,
                        ),
                        child: Text(
                          widget.description,
                          textAlign: TextAlign.justify,
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: r.sp(15),
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // ── Bouton retour flottant ────────────────────────────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: c.homeAccent,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Page information texte seule ────────────────────────────────────────────
  Widget _buildInfoPage(dynamic c, Responsive r, double bottomPad, double topPad) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: c.homeBackground,
        body: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── En-tête coloré ────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    r.w(0.06),
                    topPad + 64,
                    r.w(0.06),
                    r.w(0.08),
                  ),
                  decoration: BoxDecoration(color: c.authButtonDisabled),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Container(
                      //   padding: const EdgeInsets.all(14),
                      //   decoration: BoxDecoration(
                      //     color: Colors.white.withValues(alpha: 0.20),
                      //     shape: BoxShape.circle,
                      //   ),
                      //   child: Icon(
                      //     Icons.campaign_rounded,
                      //     color: c.homeAccent,
                      //     size: 32,
                      //   ),
                      // ),
                      SizedBox(height: r.w(0.045)),
                      Center(
                        child: Text(
                          widget.titre,
                          style: TextStyle(
                            color: c.homeAccent,
                            fontFamily: 'Lobster',
                            fontSize: r.sp(21.75),
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Corps scrollable ──────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      r.w(0.06),
                      r.w(0.06),
                      r.w(0.06),
                      bottomPad + 32,
                    ),
                    child: Text(
                      widget.description,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: r.sp(15),
                        height: 1.65,
                        color: c.homeTextPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Bouton retour ─────────────────────────────────────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: c.homeAccent,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
