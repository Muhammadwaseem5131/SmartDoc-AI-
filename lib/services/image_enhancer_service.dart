import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Enhancement preset levels for document scanning
enum EnhancementLevel {
  light,      // Minimal enhancement
  moderate,   // Balanced enhancement
  aggressive, // Maximum enhancement
}

class ImageEnhancerService {
  /// Apply binarization (threshold-based black/white conversion) to image
  /// This creates a clean binary image ideal for OCR
  static img.Image _binarize(img.Image image, {int threshold = 128}) {
    final binary = img.Image(width: image.width, height: image.height);
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        // Calculate luminance for grayscale value using standard coefficients
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        final luminance = (0.299 * r + 0.587 * g + 0.114 * b).toInt();
        
        // Binary: white (255) or black (0)
        final value = luminance > threshold ? 255 : 0;
        binary.setPixelRgb(x, y, value, value, value);
      }
    }
    
    return binary;
  }

  /// Apply unsharp mask for edge sharpening
  /// Enhances edges by subtracting a blurred version from the original
  static img.Image _sharpenWithUnsharpMask(img.Image image, 
      {double amount = 1.5, double radius = 2.0}) {
    // Create a blurred version
    var blurred = img.gaussianBlur(image, radius: radius.toInt());
    
    // Apply unsharp mask: original + (original - blurred) * amount
    final sharpened = img.Image(width: image.width, height: image.height);
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final original = image.getPixel(x, y);
        final blur = blurred.getPixel(x, y);
        
        final origR = original.r.toInt();
        final origG = original.g.toInt();
        final origB = original.b.toInt();
        
        final blurR = blur.r.toInt();
        final blurG = blur.g.toInt();
        final blurB = blur.b.toInt();
        
        // Calculate sharpened values with clamping
        final r = ((origR - blurR) * amount + origR).clamp(0, 255).toInt();
        final g = ((origG - blurG) * amount + origG).clamp(0, 255).toInt();
        final b = ((origB - blurB) * amount + origB).clamp(0, 255).toInt();
        
        sharpened.setPixelRgb(x, y, r, g, b);
      }
    }
    
    return sharpened;
  }

  /// Apply contrast enhancement using histogram stretching
  static img.Image _enhanceContrast(img.Image image, {double factor = 1.5}) {
    final result = img.Image(width: image.width, height: image.height);
    
    // Find min and max pixel values
    int minVal = 255, maxVal = 0;
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final val = (0.299 * pixel.r.toInt() + 0.587 * pixel.g.toInt() + 0.114 * pixel.b.toInt()).toInt();
        minVal = minVal > val ? val : minVal;
        maxVal = maxVal < val ? val : maxVal;
      }
    }
    
    // Stretch histogram
    final range = maxVal - minVal;
    if (range == 0) return image;
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        
        // Stretch values
        final newR = (((r - minVal) / range) * 255 * factor).clamp(0, 255).toInt();
        final newG = (((g - minVal) / range) * 255 * factor).clamp(0, 255).toInt();
        final newB = (((b - minVal) / range) * 255 * factor).clamp(0, 255).toInt();
        
        result.setPixelRgb(x, y, newR, newG, newB);
      }
    }
    
    return result;
  }

  /// Enhance image with specified level of enhancement
  /// Returns both binary and contrast-enhanced versions
  static Future<Map<String, File>> enhanceWithLevel(
    String inputPath, {
    EnhancementLevel level = EnhancementLevel.moderate,
  }) async {
    try {
      final bytes = await File(inputPath).readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      
      if (image == null) {
        return {
          'contrast': File(inputPath),
          'binary': File(inputPath),
        };
      }

      // Convert to grayscale
      image = img.grayscale(image);

      // Apply enhancement based on level
      late img.Image contrastEnhanced;
      late img.Image binary;
      
      switch (level) {
        case EnhancementLevel.light:
          contrastEnhanced = _enhanceContrast(image, factor: 1.2);
          contrastEnhanced = _sharpenWithUnsharpMask(contrastEnhanced, 
              amount: 1.0, radius: 1.5);
          binary = _binarize(contrastEnhanced, threshold: 140);
          
        case EnhancementLevel.moderate:
          contrastEnhanced = _enhanceContrast(image, factor: 1.5);
          contrastEnhanced = _sharpenWithUnsharpMask(contrastEnhanced, 
              amount: 1.5, radius: 2.0);
          binary = _binarize(contrastEnhanced, threshold: 128);
          
        case EnhancementLevel.aggressive:
          contrastEnhanced = _enhanceContrast(image, factor: 2.0);
          contrastEnhanced = _sharpenWithUnsharpMask(contrastEnhanced, 
              amount: 2.0, radius: 2.5);
          binary = _binarize(contrastEnhanced, threshold: 110);
      }

      // Save contrast-enhanced image
      final contrastPath = inputPath.replaceFirst(
          RegExp(r'\.(?=[^.]+$)'), '_enhanced_contrast.');
      final contrastBytes = img.encodeJpg(contrastEnhanced, quality: 95);
      final contrastFile = File(contrastPath);
      await contrastFile.writeAsBytes(contrastBytes);

      // Save binary image
      final binaryPath = inputPath.replaceFirst(
          RegExp(r'\.(?=[^.]+$)'), '_enhanced_binary.');
      final binaryBytes = img.encodeJpg(binary, quality: 95);
      final binaryFile = File(binaryPath);
      await binaryFile.writeAsBytes(binaryBytes);

      return {
        'contrast': contrastFile,
        'binary': binaryFile,
      };
    } catch (_) {
      // Fallback to original if anything fails
      return {
        'contrast': File(inputPath),
        'binary': File(inputPath),
      };
    }
  }

  /// Enhance image for better OCR reading (legacy method for compatibility)
  /// Uses moderate enhancement level by default
  static Future<File> enhanceForOcr(String inputPath) async {
    try {
      final enhanced = await enhanceWithLevel(
        inputPath,
        level: EnhancementLevel.moderate,
      );
      // Return the contrast-enhanced version for OCR
      return enhanced['contrast'] ?? File(inputPath);
    } catch (_) {
      return File(inputPath);
    }
  }

  /// Get enhanced binary image for maximum OCR accuracy
  static Future<File> getBinaryImage(
    String inputPath, {
    EnhancementLevel level = EnhancementLevel.moderate,
  }) async {
    try {
      final enhanced = await enhanceWithLevel(inputPath, level: level);
      return enhanced['binary'] ?? File(inputPath);
    } catch (_) {
      return File(inputPath);
    }
  }
}
