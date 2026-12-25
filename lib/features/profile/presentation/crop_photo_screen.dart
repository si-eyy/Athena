import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/top_bar_tint.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Opens the crop page over the whole app. Gives back the chosen square as a
/// PNG, or null when the user cancels. Throws [UnsupportedPhoto] when
/// [bytes] is not a picture the phone can read.
Future<Uint8List?> cropPhoto(BuildContext context, Uint8List bytes) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final still = Motion.reduced(context);
  final ui.Image photo;
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    photo = (await codec.getNextFrame()).image;
    codec.dispose();
  } on Object {
    throw const UnsupportedPhoto('unreadable');
  }
  if (!navigator.mounted) {
    photo.dispose();
    return null;
  }
  final route = PageRouteBuilder<Uint8List>(
    fullscreenDialog: true,
    transitionDuration: still
        ? Duration.zero
        : const Duration(milliseconds: 260),
    reverseTransitionDuration: still
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => CropPhotoScreen(photo: photo),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  final result = await navigator.push(route);
  // The page still shows the photo while it fades out.
  await route.completed;
  photo.dispose();
  return result;
}

/// Where the photo sits under the circle: its [zoom] (1 just covers the
/// circle) and how far its middle is from the circle's, in screen pixels.
@immutable
class PhotoCrop {
  const PhotoCrop({
    required this.photo,
    required this.circle,
    this.zoom = 1,
    this.shift = Offset.zero,
  });

  /// The photo's own size, in its pixels.
  final Size photo;

  /// The circle's width on screen.
  final double circle;
  final double zoom;
  final Offset shift;

  static const double maxZoom = 5;

  /// Screen pixels per photo pixel.
  double get scale => circle / photo.shortestSide * zoom;

  Size get shown => photo * scale;

  /// The square of the photo inside the circle, in photo pixels.
  Rect get source => Rect.fromCenter(
    center: photo.center(Offset.zero) - shift / scale,
    width: circle / scale,
    height: circle / scale,
  );

  /// Zooms to [to] around [anchor] (from the circle's middle) and moves by
  /// [by], never leaving a gap inside the circle.
  PhotoCrop change({
    double? to,
    Offset anchor = Offset.zero,
    Offset by = Offset.zero,
  }) {
    final z = (to ?? zoom).clamp(1.0, maxZoom);
    final moved = anchor + by - (anchor - shift) * (z / zoom);
    final size = photo * (circle / photo.shortestSide * z);
    final room = Offset(
      math.max(0, (size.width - circle) / 2),
      math.max(0, (size.height - circle) / 2),
    );
    return PhotoCrop(
      photo: photo,
      circle: circle,
      zoom: z,
      shift: Offset(
        moved.dx.clamp(-room.dx, room.dx),
        moved.dy.clamp(-room.dy, room.dy),
      ),
    );
  }

  /// The same part of the photo under a circle of another width.
  PhotoCrop fit(double width) => width == circle
      ? this
      : PhotoCrop(
          photo: photo,
          circle: width,
          zoom: zoom,
          shift: shift * (width / circle),
        );
}

/// Drag to move, pinch (or slide) to zoom: what is in the circle becomes
/// the profile picture.
class CropPhotoScreen extends StatefulWidget {
  const CropPhotoScreen({required this.photo, super.key});

  final ui.Image photo;

  /// The saved picture's width. The largest place shows it 75 px wide, so
  /// this is sharp on every phone and small to download.
  static const int output = 384;

  @override
  State<CropPhotoScreen> createState() => _CropPhotoScreenState();
}

class _CropPhotoScreenState extends State<CropPhotoScreen> {
  late PhotoCrop _crop = PhotoCrop(
    photo: Size(widget.photo.width.toDouble(), widget.photo.height.toDouble()),
    circle: 300,
  );
  double _startZoom = 1;
  Offset _middle = Offset.zero;
  bool _saving = false;

  Future<void> _use() async {
    if (_saving) return;
    setState(() => _saving = true);
    const side = CropPhotoScreen.output;
    final square = Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble());
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawColor(Colors.white, BlendMode.src)
      ..drawImageRect(
        widget.photo,
        _crop.source,
        square,
        Paint()..filterQuality = FilterQuality.medium,
      );
    final picture = recorder.endRecording();
    final image = await picture.toImage(side, side);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    if (mounted) Navigator.of(context).pop(data?.buffer.asUint8List());
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    setState(() {
      _crop = _crop.change(
        to: _crop.zoom * math.exp(-event.scrollDelta.dy / 400),
        anchor: event.localPosition - _middle,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TopBarTint.onHeader,
      child: Scaffold(
        backgroundColor: AppColors.darkDeep,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    AppStrings.cropTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyStrong.copyWith(
                      fontSize: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Text(
                AppStrings.cropHint,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 14,
                  color: AppColors.darkMuted,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    _middle = box.biggest.center(Offset.zero);
                    _crop = _crop.fit(
                      math.max(
                        80,
                        math.min(box.biggest.shortestSide - 40, 360),
                      ),
                    );
                    return Listener(
                      onPointerSignal: _wheel,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: (_) => _startZoom = _crop.zoom,
                        onScaleUpdate: (d) => setState(() {
                          _crop = _crop.change(
                            to: _startZoom * d.scale,
                            anchor:
                                d.localFocalPoint - d.focalPointDelta - _middle,
                            by: d.focalPointDelta,
                          );
                        }),
                        child: Semantics(
                          image: true,
                          label: AppStrings.cropTitle,
                          child: ClipRect(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _CropPainter(widget.photo, _crop),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    const Icon(
                      Icons.photo_size_select_small_rounded,
                      size: 20,
                      color: AppColors.darkMuted,
                    ),
                    Expanded(
                      child: Slider(
                        value: _crop.zoom,
                        min: 1,
                        max: PhotoCrop.maxZoom,
                        activeColor: AppColors.darkAccent,
                        inactiveColor: AppColors.darkTrack,
                        semanticFormatterCallback: (v) =>
                            AppStrings.cropZoom((v * 100).round()),
                        onChanged: (v) =>
                            setState(() => _crop = _crop.change(to: v)),
                      ),
                    ),
                    const Icon(
                      Icons.photo_size_select_large_rounded,
                      size: 20,
                      color: AppColors.darkMuted,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(
                          AppStrings.cancel,
                          style: AppTextStyles.button,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.navy,
                          disabledBackgroundColor: Colors.white54,
                          disabledForegroundColor: AppColors.navy,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving ? null : _use,
                        child: Text(
                          AppStrings.cropUse,
                          style: AppTextStyles.button,
                        ),
                      ),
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
}

/// The photo, dimmed outside the circle.
class _CropPainter extends CustomPainter {
  const _CropPainter(this.photo, this.crop);

  final ui.Image photo;
  final PhotoCrop crop;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final shown = crop.shown;
    canvas.drawImageRect(
      photo,
      Offset.zero & crop.photo,
      Rect.fromCenter(
        center: middle + crop.shift,
        width: shown.width,
        height: shown.height,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final circle = Rect.fromCircle(center: middle, radius: crop.circle / 2);
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addOval(circle),
        Paint()..color = AppColors.darkDeep.withValues(alpha: 0.72),
      )
      ..drawOval(
        circle,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.crop != crop || old.photo != photo;
}
