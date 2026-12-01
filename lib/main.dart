import 'package:flutter/material.dart';

void main() => runApp(const FrameForgeApp());

const purple = Color(0xFF713BFF);
const bg = Color(0xFF090914);
const panel = Color(0xFF151525);

class FrameForgeApp extends StatefulWidget {
  const FrameForgeApp({super.key});
  @override
  State<FrameForgeApp> createState() => _FrameForgeAppState();
}

class _FrameForgeAppState extends State<FrameForgeApp> {
  bool dark = true;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'FrameForge',
    theme: ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: dark ? bg : const Color(0xFFF1F1F7),
    ),
    home: Studio(
      dark: dark,
      toggleTheme: () => setState(() => dark = !dark),
    ),
  );
}

class Stroke {
  Stroke(this.points, this.color, this.width);
  final List<Offset> points;
  final Color color;
  final double width;
}

class Studio extends StatefulWidget {
  const Studio({super.key, required this.dark, required this.toggleTheme});
  final bool dark;
  final VoidCallback toggleTheme;
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  final frames = <List<Stroke>>[<Stroke>[]];
  final layers = <String>['Character', 'Hair', 'Clothes', 'Effects', 'BG'];
  final colors = <Color>[
    Colors.black, Colors.white, Colors.red, Colors.orange, Colors.yellow,
    Colors.green, Colors.blue, Colors.purple, Colors.pink, Colors.brown,
  ];
  int frame = 0, fps = 24, layer = 0;
  double size = 5, opacity = 1;
  Color ink = Colors.black, paper = Colors.white;
  String tool = 'Pen', easing = 'Ease In Out';
  bool grid = false;

  List<Stroke> get strokes => frames[frame];

  void addFrame() => setState(() {
    frames.insert(frame + 1, <Stroke>[]);
    frame++;
  });

  void duplicateFrame() => setState(() {
    frames.insert(frame + 1, List<Stroke>.from(strokes));
    frame++;
  });

  void deleteFrame() => setState(() {
    if (frames.length == 1) {
      strokes.clear();
    } else {
      frames.removeAt(frame);
      frame = frame.clamp(0, frames.length - 1);
    }
  });

  void begin(Offset p) => setState(() {
    strokes.add(Stroke(
      [p],
      tool == 'Eraser' ? paper : ink.withOpacity(opacity),
      tool == 'Eraser' ? size * 4 : size,
    ));
  });

  void extend(Offset p) {
    if (strokes.isEmpty) return;
    setState(() {
      final old = strokes.last;
      strokes[strokes.length - 1] =
          Stroke([...old.points, p], old.color, old.width);
    });
  }

  Widget card(String title, Widget child, {Widget? action}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: panel,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title,
          style: const TextStyle(fontWeight: FontWeight.bold))),
        if (action != null) action,
      ]),
      const SizedBox(height: 10),
      child,
    ]),
  );

  Widget toolButton(String name, IconData icon) => IconButton(
    tooltip: name,
    onPressed: () => setState(() => tool = name),
    style: IconButton.styleFrom(
      backgroundColor: tool == name ? purple : Colors.transparent,
      foregroundColor: tool == name ? Colors.white : null,
    ),
    icon: Icon(icon),
  );

  Widget brushPanel() => card('Brush Settings', Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Tool: $tool'),
      Wrap(children: [
        toolButton('Pen', Icons.edit),
        toolButton('Brush', Icons.brush),
        toolButton('Eraser', Icons.auto_fix_off),
        toolButton('Lasso', Icons.gesture),
        toolButton('Bucket', Icons.format_color_fill),
      ]),
      Text('Size: ${size.round()} px'),
      Slider(value: size, min: 1, max: 80,
        onChanged: (v) => setState(() => size = v)),
      Text('Opacity: ${(opacity * 100).round()}%'),
      Slider(value: opacity,
        onChanged: (v) => setState(() => opacity = v)),
      const Text('Color palette'),
      Wrap(spacing: 7, children: colors.map((c) => GestureDetector(
        onTap: () => setState(() => ink = c),
        child: Container(width: 27, height: 27,
          decoration: BoxDecoration(
            color: c, shape: BoxShape.circle,
            border: Border.all(
              color: ink == c ? purple : Colors.white30,
              width: ink == c ? 3 : 1,
            ),
          )),
      )).toList()),
    ],
  ));

  Widget canvasPanel() => card('Canvas', Column(children: [
    Wrap(children: [
      toolButton('Select', Icons.near_me),
      toolButton('Lasso', Icons.gesture),
      toolButton('Pen', Icons.edit),
      toolButton('Brush', Icons.brush),
      toolButton('Eraser', Icons.auto_fix_off),
      IconButton(
        tooltip: 'Toggle grid',
        onPressed: () => setState(() => grid = !grid),
        icon: Icon(Icons.grid_on, color: grid ? purple : null),
      ),
      IconButton(
        tooltip: 'Undo',
        onPressed: () {
          if (strokes.isNotEmpty) setState(() => strokes.removeLast());
        },
        icon: const Icon(Icons.undo),
      ),
      IconButton(
        tooltip: 'Canvas color',
        onPressed: () => setState(() => paper =
          paper == Colors.white ? const Color(0xFF202020) : Colors.white),
        icon: const Icon(Icons.palette),
      ),
    ]),
    Container(
      height: 330, width: double.infinity, color: Colors.black,
      alignment: Alignment.center,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: GestureDetector(
          onPanStart: (d) => begin(d.localPosition),
          onPanUpdate: (d) => extend(d.localPosition),
          child: ClipRect(child: CustomPaint(
            painter: CanvasPainter(strokes, paper, grid),
            child: const SizedBox.expand(),
          )),
        ),
      ),
    ),
    const SizedBox(height: 6),
    Text('Frame ${frame + 1}  •  $fps FPS'),
  ]));

  Widget easingPanel() {
    const options = [
      'No Ease (0 / Linear)', 'Classic Ease (-100 to 100)',
      'Ease In', 'Ease Out', 'Ease In and Out',
      'Quad (In, Out, In and Out)', 'Cubic (In, Out, In and Out)',
      'Quart (In, Out, In and Out)', 'Quint (In, Out, In and Out)',
      'Sine (In, Out, In and Out)', 'Circ (In, Out, In and Out)',
      'Back (In, Out, In and Out)', 'Elastic (In, Out, In and Out)',
      'Bounce (In, Out, In and Out)', 'Custom Ease',
      'Saved Eases / Motion Presets', 'Per-Property Easing',
    ];
    return card('Keyframe & Easing', Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Easing'),
        DropdownButtonFormField<String>(
          value: easing, isExpanded: true,
          items: options.map((v) =>
            DropdownMenuItem(value: v, child: Text(v,
              style: const TextStyle(fontSize: 11)))).toList(),
          onChanged: (v) { if (v != null) setState(() => easing = v); },
        ),
        const SizedBox(height: 12),
        SizedBox(height: 100, child: CustomPaint(
          painter: CurvePainter(), size: const Size(double.infinity, 100))),
        const Text('Duration'),
        const Slider(value: .5, onChanged: null),
      ],
    ));
  }

  Widget layerPanel() => card('Layers', Column(children: [
    ...List.generate(layers.length, (i) => ListTile(
      dense: true, selected: layer == i,
      leading: const Icon(Icons.visibility_outlined),
      title: Text(layers[i]),
      onTap: () => setState(() => layer = i),
    )),
    TextButton.icon(
      onPressed: () => setState(() => layers.add('Layer ${layers.length + 1}')),
      icon: const Icon(Icons.add), label: const Text('Add Layer')),
  ]));

  Widget timelinePanel() => card('Animation Timeline',
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(
          onPressed: () => setState(() => frame = (frame - 1).clamp(0, frames.length - 1)),
          icon: const Icon(Icons.skip_previous)),
        IconButton(onPressed: () {}, icon: const Icon(Icons.play_arrow)),
        IconButton(
          onPressed: () => setState(() => frame = (frame + 1).clamp(0, frames.length - 1)),
          icon: const Icon(Icons.skip_next)),
        const Spacer(),
        DropdownButton<int>(
          value: fps,
          items: [8, 12, 15, 24, 30, 60].map((v) =>
            DropdownMenuItem(value: v, child: Text('$v FPS'))).toList(),
          onChanged: (v) { if (v != null) setState(() => fps = v); },
        ),
      ]),
      SizedBox(height: 70, child: ListView.builder(
        scrollDirection: Axis.horizontal, itemCount: frames.length,
        itemBuilder: (context, i) => GestureDetector(
          onTap: () => setState(() => frame = i),
          child: Container(
            width: 60, margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: frame == i ? purple : const Color(0xFF29293D),
              borderRadius: BorderRadius.circular(7)),
            child: Center(child: Text('F${i + 1}')),
          ),
        ),
      )),
      Wrap(spacing: 8, children: [
        FilledButton.icon(onPressed: addFrame,
          icon: const Icon(Icons.add), label: const Text('Add Frame')),
        OutlinedButton.icon(onPressed: duplicateFrame,
          icon: const Icon(Icons.copy), label: const Text('Duplicate')),
        OutlinedButton.icon(onPressed: deleteFrame,
          icon: const Icon(Icons.delete), label: const Text('Delete')),
      ]),
    ]));

  Widget audioPanel() => card('Audio Timeline', Column(children: [
    const Icon(Icons.graphic_eq, color: purple, size: 36),
    const Text('Audio tools will be connected in a later build'),
    Wrap(spacing: 8, children: [
      OutlinedButton.icon(onPressed: () {},
        icon: const Icon(Icons.audio_file), label: const Text('Import Audio')),
      OutlinedButton.icon(onPressed: () {},
        icon: const Icon(Icons.mic), label: const Text('Record')),
    ]),
    const Text('Volume'),
    const Slider(value: 1, onChanged: null),
    const Text('Fade In / Fade Out'),
    const Slider(value: 0, onChanged: null),
  ]));

  Widget sfxPanel() => card('SFX Library', Wrap(spacing: 6, children: [
    'Whoosh', 'Impact', 'Click', 'Pop', 'Boom', 'Magic',
    'Explosion', 'Footsteps', 'Wind'
  ].map((s) => ActionChip(
    avatar: const Icon(Icons.volume_up, size: 15),
    label: Text(s), onPressed: () {},
  )).toList()));

  Widget projectPanel() => card('Project Creation', Column(children: [
    DropdownButtonFormField<String>(
      value: 'YouTube 1080p', isExpanded: true,
      items: ['YouTube 1080p', 'YouTube 720p', 'TikTok Vertical',
        'Instagram Square', '4K', 'Custom Canvas']
        .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
      onChanged: (_) {},
      decoration: const InputDecoration(labelText: 'Canvas preset'),
    ),
    const SizedBox(height: 8),
    const Text('Default canvas color: White'),
    FilledButton(onPressed: () {}, child: const Text('Create Project')),
  ]));

  Widget settingsPanel() => card('Settings', Column(children: [
    SwitchListTile(
      title: const Text('Dark Theme'),
      value: widget.dark,
      onChanged: (_) => widget.toggleTheme()),
    const ListTile(
      leading: Icon(Icons.cloud_outlined),
      title: Text('Google Cloud Sync'),
      subtitle: Text('Integration not connected yet')),
    const ListTile(
      leading: Icon(Icons.account_circle_outlined),
      title: Text('Account'),
      subtitle: Text('Sign-in integration not connected yet')),
  ]));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: panel,
      title: const Row(children: [
        Icon(Icons.play_circle_fill, color: purple),
        SizedBox(width: 8),
        Text('FrameForge', style: TextStyle(fontWeight: FontWeight.w900)),
      ]),
      actions: [
        const Icon(Icons.cloud_outlined),
        const SizedBox(width: 5),
        const Text('Local Project'),
        IconButton(onPressed: widget.toggleTheme,
          icon: const Icon(Icons.settings)),
      ],
    ),
    body: SafeArea(child: LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 1100;
      final tablet = c.maxWidth >= 700;
      if (wide) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 220, child: brushPanel()),
              const SizedBox(width: 10),
              Expanded(flex: 5, child: canvasPanel()),
              const SizedBox(width: 10),
              SizedBox(width: 245, child: Column(children: [
                easingPanel(), const SizedBox(height: 10), layerPanel()])),
            ]),
            const SizedBox(height: 10),
            timelinePanel(),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: audioPanel()), const SizedBox(width: 8),
              Expanded(child: sfxPanel()), const SizedBox(width: 8),
              Expanded(child: projectPanel()), const SizedBox(width: 8),
              Expanded(child: settingsPanel()),
            ]),
          ]),
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          if (tablet) Row(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(child: brushPanel()), const SizedBox(width: 8),
              Expanded(flex: 2, child: canvasPanel())])
          else ...[canvasPanel(), const SizedBox(height: 10), brushPanel()],
          const SizedBox(height: 10),
          if (tablet) Row(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(child: easingPanel()), const SizedBox(width: 8),
              Expanded(child: layerPanel())])
          else ...[easingPanel(), const SizedBox(height: 10), layerPanel()],
          const SizedBox(height: 10),
          timelinePanel(), const SizedBox(height: 10),
          audioPanel(), const SizedBox(height: 10),
          sfxPanel(), const SizedBox(height: 10),
          projectPanel(), const SizedBox(height: 10), settingsPanel(),
        ]),
      );
    })),
  );
}

class CanvasPainter extends CustomPainter {
  CanvasPainter(this.strokes, this.background, this.grid);
  final List<Stroke> strokes;
  final Color background;
  final bool grid;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(background, BlendMode.src);
    if (grid) {
      final p = Paint()..color = Colors.grey.withOpacity(.25)..strokeWidth = .5;
      for (double x = 0; x < size.width; x += 25) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (double y = 0; y < size.height; y += 25) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    }
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final p = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2,
          Paint()..color = stroke.color);
      } else {
        final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
        for (final point in stroke.points.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(path, p);
      }
    }
  }
  @override
  bool shouldRepaint(covariant CanvasPainter oldDelegate) => true;
}

class CurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = Colors.white12..strokeWidth = 1;
    for (int i = 1; i < 4; i++) {
      canvas.drawLine(Offset(size.width * i / 4, 0),
        Offset(size.width * i / 4, size.height), grid);
      canvas.drawLine(Offset(0, size.height * i / 4),
        Offset(size.width, size.height * i / 4), grid);
    }
    final path = Path()
      ..moveTo(0, size.height - 4)
      ..cubicTo(size.width * .3, size.height,
        size.width * .65, 0, size.width, 4);
    canvas.drawPath(path, Paint()
      ..color = purple..strokeWidth = 3..style = PaintingStyle.stroke);
  }
  @override
  bool shouldRepaint(covariant CurvePainter oldDelegate) => false;
}
