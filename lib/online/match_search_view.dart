import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';
import '../widgets/avatar_view.dart';
import 'online_service.dart';

/// Matchmaking screen body: a radar sweep, seats that fill in as players join,
/// and a running timer.
class MatchSearchView extends StatefulWidget {
  const MatchSearchView({
    super.key,
    required this.players,
    required this.maxPlayers,
    required this.seatColors,
    required this.myUid,
    required this.gameTitle,
  });

  final List<RoomPlayer> players;
  final int maxPlayers;
  final List<int> seatColors;
  final String myUid;
  final String gameTitle;

  @override
  State<MatchSearchView> createState() => _MatchSearchViewState();
}

class _MatchSearchViewState extends State<MatchSearchView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  late final Timer _t;
  int _secs = 0;

  static const _tips = [
    'Roll a 6 to bring a token out of your base.',
    'Stars and start squares are safe from capture.',
    'Capturing a token gives you another turn.',
    'Three 6s in a row cancel your turn.',
  ];

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secs++);
    });
  }

  @override
  void dispose() {
    _t.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final found = widget.players.length;
    final full = found >= widget.maxPlayers;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        children: [
          Text(
            widget.gameTitle.toUpperCase(),
            style: const TextStyle(
              letterSpacing: 4,
              color: Colors.amber,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            full ? 'MATCH FOUND' : 'FINDING PLAYERS',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            full
                ? 'Get ready…'
                : '${_secs ~/ 60}:${(_secs % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => CustomPaint(
                    painter: _RadarPainter(_c.value, full),
                    child: Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF1E1A33),
                          border: Border.all(color: Colors.amber, width: 3),
                        ),
                        alignment: Alignment.center,
                        child: AvatarView(
                          widget.players
                              .firstWhere(
                                (p) => p.uid == widget.myUid,
                                orElse: () => widget.players.first,
                              )
                              .avatar,
                          size: 78,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.maxPlayers; i++)
                _Slot(
                  player: i < found ? widget.players[i] : null,
                  color: i < found ? playerColors[widget.seatColors[i]] : null,
                  isMe: i < found && widget.players[i].uid == widget.myUid,
                  pulse: _c,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$found of ${widget.maxPlayers} players ready',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Container(
              key: ValueKey(_secs ~/ 4 % _tips.length),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withValues(alpha: .06),
              ),
              child: Row(
                children: [
                  const Text('💡', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _tips[_secs ~/ 4 % _tips.length],
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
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

class _Slot extends StatelessWidget {
  const _Slot({
    required this.player,
    required this.color,
    required this.isMe,
    required this.pulse,
  });

  final RoomPlayer? player;
  final Color? color;
  final bool isMe;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final p = player;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        children: [
          AnimatedScale(
            scale: p == null ? .92 : 1,
            duration: const Duration(milliseconds: 450),
            curve: Curves.elasticOut,
            child: Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E1A33),
                border: Border.all(
                  color: color ?? Colors.white24,
                  width: p == null ? 2 : 4,
                ),
                boxShadow: p == null
                    ? null
                    : [
                        BoxShadow(
                          color: color!.withValues(alpha: .6),
                          blurRadius: 14,
                        ),
                      ],
              ),
              child: p == null
                  ? FadeTransition(
                      opacity: Tween(begin: .25, end: .9).animate(
                        CurvedAnimation(parent: pulse, curve: Curves.easeInOut),
                      ),
                      child: const Icon(
                        Icons.person_search,
                        color: Colors.white54,
                        size: 28,
                      ),
                    )
                  : AvatarView(p.avatar, size: 56),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 70,
            child: Text(
              p == null ? 'Searching…' : (isMe ? 'You' : p.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p == null ? Colors.white38 : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t, this.done);
  final double t;
  final bool done;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final base = done ? Colors.greenAccent : Colors.amber;
    // Expanding rings.
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        r * (.3 + .7 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = base.withValues(alpha: (1 - p) * .6),
      );
    }
    // Rotating sweep.
    if (!done) {
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(t * 2 * pi);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = SweepGradient(
            colors: [base.withValues(alpha: 0), base.withValues(alpha: .35)],
            stops: const [.75, 1],
          ).createShader(rect),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => true;
}
