enum ArtStyle {
  indianMiniature,
  etherealCosmic,
  watercolor,
  // modernMinimal, // Temporarily disabled – uncomment to re-enable
  mandala,
  // warliFolkArt, // Temporarily disabled – uncomment to re-enable
  templeStonCarving,
}

extension ArtStyleExtension on ArtStyle {
  String get nameKey {
    switch (this) {
      case ArtStyle.indianMiniature:
        return 'style_indian_miniature';
      case ArtStyle.etherealCosmic:
        return 'style_ethereal_cosmic';
      case ArtStyle.watercolor:
        return 'style_watercolor';
      // case ArtStyle.modernMinimal:
      //   return 'style_modern_minimal';
      case ArtStyle.mandala:
        return 'style_mandala';
      // case ArtStyle.warliFolkArt:
      //   return 'style_warli_folk_art';
      case ArtStyle.templeStonCarving:
        return 'style_temple_stone_carving';
    }
  }

  String get descKey => '${nameKey}_desc';

  String get previewAsset {
    switch (this) {
      case ArtStyle.indianMiniature:
        return 'assets/style_previews/indian_miniature.png';
      case ArtStyle.etherealCosmic:
        return 'assets/style_previews/ethereal_cosmic.png';
      case ArtStyle.watercolor:
        return 'assets/style_previews/watercolor.png';
      // case ArtStyle.modernMinimal:
      //   return 'assets/style_previews/modern_minimal.png';
      case ArtStyle.mandala:
        return 'assets/style_previews/mandala.png';
      // case ArtStyle.warliFolkArt:
      //   return 'assets/style_previews/warli_folk_art.png';
      case ArtStyle.templeStonCarving:
        return 'assets/style_previews/temple_stone_carving.png';
    }
  }

  String get promptTemplate {
    switch (this) {
      case ArtStyle.indianMiniature:
        return 'A traditional Rajasthani miniature painting depicting the following spiritual concept: {verse}. '
            'Rich jewel-tone colors with gold leaf borders, intricate floral patterns in the margins, '
            'flat perspective with detailed figures in the Mughal miniature style. '
            'Ornate border decorations with peacocks and lotus motifs.';
      case ArtStyle.etherealCosmic:
        return 'An ethereal cosmic scene depicting the following spiritual concept: {verse}. '
            'A glowing divine figure surrounded by swirling galaxies and nebulae, '
            'celestial light rays emanating outward, deep indigo and gold color palette, '
            'mystical atmosphere with floating lotus petals drifting through space, dreamlike luminous quality.';
      case ArtStyle.watercolor:
        return 'A soft watercolor painting depicting the following spiritual concept: {verse}. '
            'Gentle flowing brushstrokes with bleeding colors, serene and meditative mood, '
            'muted earth tones with touches of saffron and turquoise, '
            'white space around the edges, hand-painted artistic quality with visible paper texture.';
      // case ArtStyle.modernMinimal:
      //   return 'A clean modern minimalist illustration of the following spiritual concept: {verse}. '
      //       'Geometric shapes, flat design with a limited color palette of saffron, white, and deep blue, '
      //       'large areas of negative space, contemporary spiritual aesthetic, '
      //       'subtle sacred geometry elements, bold simple forms.';
      case ArtStyle.mandala:
        return 'An intricate mandala pattern inspired by the following spiritual concept: {verse}. '
            'Sacred geometry with concentric circles and lotus patterns, '
            'symmetrical design radiating from the center, gold and deep purple color scheme on a dark background, '
            'meditative and hypnotic quality, extremely high detail and precision.';
      // case ArtStyle.warliFolkArt:
      //   return 'A Warli tribal art style illustration depicting the following spiritual concept: {verse}. '
      //       'White stick figures and geometric patterns on a warm terracotta/earth brown background, '
      //       'simple yet expressive folk art aesthetic, traditional Indian tribal motifs, '
      //       'circular dance formations intertwined with nature elements like trees and animals.';
      case ArtStyle.templeStonCarving:
        return 'A photorealistic rendering of the following spiritual concept depicted as an ancient Indian temple '
            'stone relief carving: {verse}. Intricate sculptural details reminiscent of Khajuraho or Ellora caves, '
            'warm sandstone texture with natural grain, dramatic side lighting creating deep shadows, '
            'archaeological art quality, sacred figures and symbols carved in high relief.';
    }
  }

  static ArtStyle fromName(String name) {
    return ArtStyle.values.firstWhere(
      (s) => s.name == name,
      orElse: () => ArtStyle.indianMiniature,
    );
  }
}
