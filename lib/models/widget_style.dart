/// Layout styles for the home screen widget.
enum WidgetStyle {
  /// Wallpaper image with AI-generated motivational one-liner overlay.
  imageOneLiner,

  /// Wallpaper image with Sanskrit shloka overlay.
  imageShloka,

  /// Wallpaper image with English/Hindi translation overlay.
  imageTranslation,

  /// Just the generated wallpaper image, no text.
  imageOnly,

  /// Minimalist card showing only the motivational one-liner.
  oneLinerOnly,

  /// Elegant card with Sanskrit shloka text.
  shlokaOnly,

  /// Card with Sanskrit shloka and its translation below.
  shlokaTranslation,

  /// Full verse card: reference, shloka, translation, and one-liner.
  verseOfTheDay,
}

extension WidgetStyleExtension on WidgetStyle {
  String get nameKey {
    switch (this) {
      case WidgetStyle.imageOneLiner:
        return 'widget_image_one_liner';
      case WidgetStyle.imageShloka:
        return 'widget_image_shloka';
      case WidgetStyle.imageTranslation:
        return 'widget_image_translation';
      case WidgetStyle.imageOnly:
        return 'widget_image_only';
      case WidgetStyle.oneLinerOnly:
        return 'widget_one_liner_only';
      case WidgetStyle.shlokaOnly:
        return 'widget_shloka_only';
      case WidgetStyle.shlokaTranslation:
        return 'widget_shloka_translation';
      case WidgetStyle.verseOfTheDay:
        return 'widget_verse_of_the_day';
    }
  }

  String get descKey => '${nameKey}_desc';

  /// Whether this style shows the wallpaper image as background.
  bool get hasImage {
    switch (this) {
      case WidgetStyle.imageOneLiner:
      case WidgetStyle.imageShloka:
      case WidgetStyle.imageTranslation:
      case WidgetStyle.imageOnly:
        return true;
      case WidgetStyle.oneLinerOnly:
      case WidgetStyle.shlokaOnly:
      case WidgetStyle.shlokaTranslation:
      case WidgetStyle.verseOfTheDay:
        return false;
    }
  }

  static WidgetStyle fromName(String name) {
    return WidgetStyle.values.firstWhere(
      (s) => s.name == name,
      orElse: () => WidgetStyle.imageOneLiner,
    );
  }
}
