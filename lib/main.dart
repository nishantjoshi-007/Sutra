import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sutra/screens/home_screen.dart';
import 'package:sutra/screens/gallery_screen.dart';
import 'package:sutra/screens/settings_screen.dart';
import 'package:sutra/services/wallpaper_service.dart';
import 'package:sutra/services/api_key_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables (non-fatal if missing — user provides keys at runtime)
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env may not exist in open-source builds — that's fine
  }

  // Initialize Hive
  await Hive.initFlutter();
  await Hive.openBox('settings');
  await Hive.openBox('wallpaperHistory');
  await Hive.openBox('verseCache');
  await Hive.openBox('insightCache');

  // Initialize localization
  await EasyLocalization.ensureInitialized();

  // Schedule daily wallpaper generation
  final wallpaperService = WallpaperService();
  await wallpaperService.scheduleDailyGeneration();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('hi')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const SutraApp(),
    ),
  );
}

class SutraApp extends StatelessWidget {
  const SutraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sutra',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const MainNavigation(),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFF9933), // Saffron — spiritual, Indian
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF121212)
          : const Color(0xFFFAF8F5),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final GlobalKey<SettingsScreenState> _settingsKey =
      GlobalKey<SettingsScreenState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const HomeScreen(),
      const GalleryScreen(),
      SettingsScreen(key: _settingsKey),
    ];
    _checkApiKeyOnFirstLaunch();
  }

  Future<void> _checkApiKeyOnFirstLaunch() async {
    final hasKey = await ApiKeyService().hasGeminiApiKey();
    if (!hasKey && mounted) {
      // Wait for the first frame so context is ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showApiKeyDialog();
      });
    }
  }

  Future<void> _showApiKeyDialog() async {
    final controller = TextEditingController();
    String? errorText;
    bool isValidating = false;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('api_key_required'.tr()),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('api_key_prompt'.tr()),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final uri = Uri.parse(
                          'https://aistudio.google.com/app/apikey',
                        );
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (e) {
                        // Ignore errors silently
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Get API Key from AI Studio'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    enabled: !isValidating,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.key),
                      errorText: errorText,
                      errorMaxLines: 3,
                    ),
                    obscureText: true,
                    autofocus: true,
                    onChanged: (_) {
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                  ),
                  if (isValidating) ...[
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('Verifying API key…'),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isValidating ? null : () => Navigator.pop(ctx),
                  child: Text('skip'.tr()),
                ),
                FilledButton(
                  onPressed: isValidating
                      ? null
                      : () async {
                          final key = controller.text.trim();
                          if (key.isEmpty) return;

                          setDialogState(() {
                            isValidating = true;
                            errorText = null;
                          });

                          final validationError =
                              await ApiKeyService.validateApiKey(key);

                          if (!ctx.mounted) return;

                          if (validationError != null) {
                            setDialogState(() {
                              isValidating = false;
                              errorText = validationError;
                            });
                          } else {
                            Navigator.pop(ctx, key);
                          }
                        },
                  child: Text('save'.tr()),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      await ApiKeyService().setGeminiApiKey(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          setState(() => _currentIndex = i);
          if (i == 2) {
            _settingsKey.currentState?.refresh();
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: 'home'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.collections_outlined),
            selectedIcon: const Icon(Icons.collections),
            label: 'gallery'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: 'settings'.tr(),
          ),
        ],
      ),
    );
  }
}
