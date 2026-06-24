import 'dart:ui';

class ImageDisplayRect {
  const ImageDisplayRect({
    required this.rect,
    required this.imageWidth,
    required this.imageHeight,
  });

  final Rect rect;
  final double imageWidth;
  final double imageHeight;
}

class CoordinateHelper {
  CoordinateHelper._();

  static ImageDisplayRect computeDisplayRect({
    required Size containerSize,
    required double imageWidth,
    required double imageHeight,
  }) {
    final imageAspect = imageWidth / imageHeight;
    final containerAspect = containerSize.width / containerSize.height;

    double displayWidth;
    double displayHeight;

    if (imageAspect > containerAspect) {
      displayWidth = containerSize.width;
      displayHeight = containerSize.width / imageAspect;
    } else {
      displayHeight = containerSize.height;
      displayWidth = containerSize.height * imageAspect;
    }

    final left = (containerSize.width - displayWidth) / 2;
    final top = (containerSize.height - displayHeight) / 2;

    return ImageDisplayRect(
      rect: Rect.fromLTWH(left, top, displayWidth, displayHeight),
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
  }

  static Offset? screenToNormalized(
    Offset screenPoint,
    ImageDisplayRect display,
  ) {
    if (!display.rect.contains(screenPoint)) return null;

    final relativeX = (screenPoint.dx - display.rect.left) / display.rect.width;
    final relativeY = (screenPoint.dy - display.rect.top) / display.rect.height;
    return Offset(relativeX.clamp(0.0, 1.0), relativeY.clamp(0.0, 1.0));
  }

  static Offset normalizedToScreen(Offset normalized, ImageDisplayRect display) {
    return Offset(
      display.rect.left + normalized.dx * display.rect.width,
      display.rect.top + normalized.dy * display.rect.height,
    );
  }
}
