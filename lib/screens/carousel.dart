import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:etv/config/config.dart';
import 'package:etv/models/models.dart';
import 'package:etv/screens/detailsImages.dart';
import 'package:etv/services/api_client.dart';
import 'package:socket_io_client_new/socket_io_client_new.dart' as io;

class PromoStripWidget extends StatefulWidget {
  const PromoStripWidget({super.key});

  @override
  State<PromoStripWidget> createState() => _PromoStripWidgetState();
}

class _PromoStripWidgetState extends State<PromoStripWidget> {
  List<ImageModel> _images = [];
  bool _loading = true;
  int _current = 0;
  io.Socket? _socket;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  static const String _base = '$kBaseUrl/';

  @override
  void initState() {
    super.initState();
    _charger();
    _connectSocket();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _socket?.off('connect');
    _socket?.off('images_modifiees');
    _socket?.off('disconnect');
    _socket?.offAny();
    _socket?.disconnect();
    _socket?.dispose();
    super.dispose();
  }

  void _connectSocket() {
    try {
      _socket = io.io(
        kBaseUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .build(),
      );
      _socket!.connect();
      _socket!.on('connect', (_) {
        _reconnectAttempt = 0;
        _charger();
      });
      _socket!.on('images_modifiees', (_) => _charger());
      _socket!.on('disconnect', (_) {
        if (!mounted) return;
        // Backoff progressif (3s, 6s, 9s...) plafonné à 30s, au lieu de
        // marteler le serveur toutes les 3s indéfiniment.
        final delai = Duration(
          seconds: (3 * (_reconnectAttempt + 1)).clamp(3, 30),
        );
        _reconnectAttempt++;
        _reconnectTimer?.cancel();
        _reconnectTimer = Timer(delai, () {
          if (mounted) _connectSocket();
        });
      });
    } catch (_) {}
  }

  Future<void> _charger() async {
    try {
      final res = await ApiClient.instance.get(
        'getImages.php',
        timeout: const Duration(seconds: 10),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _images = List<ImageModel>.from(
              data['images'].map((i) => ImageModel.fromJson(i)),
            ).where((i) => i.statut.toLowerCase() == 'actif').toList();
          });
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _images.isEmpty) return const SizedBox.shrink();

    final c = Config.colors;
    final Color accent = c.homeButtonPrimary;
    final Color dotInactive = Colors.white.withValues(alpha: 0.50);
    final double screenHeight = MediaQuery.of(context).size.height;
    final double carouselHeight =
        screenHeight *
        0.16; // hauteur du carousel à 16% de la hauteur de l'écran
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'ACTUALITÉS & OFFRES',
                  style: TextStyle(
                    color: accent.withValues(alpha: 0.65),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              CarouselSlider.builder(
                itemCount: _images.length,
                itemBuilder: (ctx, i, _) {
                  final item = _images[i];
                  final url = item.hasImage ? (_base + item.lien_image) : null;
                  return TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0.8, end: 1.0),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    builder: (context, double scale, child) {
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailsImages(
                            imageUrl: url,
                            titre: item.titre,
                            description: item.description,
                          ),
                        ),
                      ),
                      child: item.hasImage
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: CachedNetworkImage(
                                imageUrl: url!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                // Bannière large ~16% de la hauteur d'écran :
                                // pas besoin de décoder l'image en pleine résolution.
                                memCacheWidth: 800,
                                errorWidget: (context, url, error) => Container(
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: accent.withValues(alpha: 0.3),
                                    size: 28,
                                  ),
                                ),
                              ),
                            )
                          : _buildInfoCard(
                              item.titre,
                              item.description,
                              accent,
                              c,
                            ),
                    ),
                  );
                },
                options: CarouselOptions(
                  height: carouselHeight,
                  viewportFraction: 0.80,
                  autoPlay: _images.isNotEmpty,
                  autoPlayInterval: const Duration(seconds: 4),
                  autoPlayAnimationDuration: const Duration(milliseconds: 700),
                  autoPlayCurve: Curves.easeInOutCubic,
                  enlargeCenterPage: true,
                  enlargeFactor: 0.20,
                  padEnds: true,
                  onPageChanged: (i, _) => setState(() => _current = i),
                ),
              ),
              if (_images.length > 1)
                Positioned(
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(
                        alpha: 0.35,
                      ), // fond sombre semi-transparent
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_images.length, (i) {
                        final bool active = i == _current;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: active ? 10 : 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: active ? accent : dotInactive,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String titre,
    String description,
    Color accent,
    dynamic c,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: c.authButtonDisabled,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.30), width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.campaign_rounded, color: c.homeAccent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  titre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.homeAccent,
                    fontWeight: FontWeight.bold,
                    //fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    //fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              color: c.homeAccent,
              size: 13,
            ),
          ),
        ],
      ),
    );
  }
}
