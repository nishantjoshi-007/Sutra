class GeminiModel {
  final String id;
  final String label;
  final String costPerImage;
  final double costNumeric; // For monthly estimate calculation

  const GeminiModel({
    required this.id,
    required this.label,
    required this.costPerImage,
    required this.costNumeric,
  });
}

class GeminiConfig {
  static const String defaultModelId = 'gemini-3.1-flash-image-preview';

  static const List<GeminiModel> availableModels = [
    GeminiModel(
      id: 'gemini-2.0-flash',
      label: 'Flash 2.0 (Free)',
      costPerImage: '\$0',
      costNumeric: 0.0,
    ),
    GeminiModel(
      id: 'gemini-2.5-flash-image',
      label: 'Flash 2.5 (Standard)',
      costPerImage: '~\$0.04',
      costNumeric: 0.04,
    ),
    GeminiModel(
      id: 'gemini-3.1-flash-image-preview',
      label: 'Flash 3.1 (Default)',
      costPerImage: '~\$0.07',
      costNumeric: 0.07,
    ),
    GeminiModel(
      id: 'gemini-3-pro-image-preview',
      label: 'Pro 3.0 (Premium)',
      costPerImage: '~\$0.13',
      costNumeric: 0.13,
    ),
  ];

  static GeminiModel getModel(String id) {
    return availableModels.firstWhere(
      (m) => m.id == id,
      orElse: () => availableModels[2], // Default to Flash 3.1
    );
  }

  static String estimateMonthlyCost(String modelId, {int dailyAvg = 1}) {
    final model = getModel(modelId);
    final monthly = model.costNumeric * dailyAvg * 30;
    if (monthly == 0) return 'Free';
    return '\$${monthly.toStringAsFixed(2)}';
  }
}
