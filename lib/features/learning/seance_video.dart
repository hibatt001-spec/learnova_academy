// Lecteur de la vidéo d'une séance, servie par le serveur projet_svt :
//   GET {API_BASE_URL}/video/{id}   (ex: /video/1.1)
// Si la vidéo n'a pas encore été fabriquée (python generer_videos.py), le
// serveur répond 404 et on affiche un message au lieu de planter.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/colors.dart';

class SeanceVideo extends StatefulWidget {
  final String seanceId;
  const SeanceVideo({super.key, required this.seanceId});

  @override
  State<SeanceVideo> createState() => _SeanceVideoState();
}

class _SeanceVideoState extends State<SeanceVideo> {
  late final VideoPlayerController _c;
  bool _ready = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.networkUrl(
        Uri.parse('${AppConfig.apiBaseUrl}/video/${widget.seanceId}'));
    _c.initialize().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((Object e) {
      debugPrint('Vidéo ${widget.seanceId} : $e');
      if (mounted) setState(() => _error = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return _box(const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          "Vidéo indisponible pour le moment.\n"
          "Vérifie que le serveur est lancé et que la vidéo est générée.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, height: 1.4),
        ),
      ));
    }
    if (!_ready) {
      return _box(const CircularProgressIndicator(color: Colors.white));
    }
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: _c.value.aspectRatio,
          child: GestureDetector(
            onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
            child: VideoPlayer(_c),
          ),
        ),
      ),
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: _c,
        builder: (context, v, _) => Row(children: [
          IconButton(
            icon: Icon(
                v.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                color: kPrimary,
                size: 36),
            onPressed: () => v.isPlaying ? _c.pause() : _c.play(),
          ),
          Expanded(
            child: VideoProgressIndicator(_c,
                allowScrubbing: true,
                colors: VideoProgressColors(
                    playedColor: kPrimary, backgroundColor: kSoft)),
          ),
          const SizedBox(width: 8),
          Text('${_fmt(v.position)} / ${_fmt(v.duration)}',
              style: const TextStyle(fontSize: 12, color: kInk)),
        ]),
      ),
    ]);
  }

  Widget _box(Widget child) => Container(
        height: 190,
        decoration: BoxDecoration(
          color: const Color(0xFF1F5B63),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFB98A5B), width: 4),
        ),
        child: Center(child: child),
      );
}
