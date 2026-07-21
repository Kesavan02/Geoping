import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../../core/theme/theme_cubit.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onMenuPressed;
  const SettingsScreen({super.key, this.onMenuPressed});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _enableNotifications = true;
  bool _highAccuracy = true;
  double _defaultRadius = 500.0;

  String? _customSoundPath;
  final AudioPlayer _previewPlayer = AudioPlayer();
  bool _isPlayingPreview = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _enableNotifications = prefs.getBool('enable_notifications') ?? true;
      _highAccuracy = prefs.getBool('high_accuracy_gps') ?? true;
      _defaultRadius = prefs.getDouble('default_alarm_radius') ?? 500.0;
      _customSoundPath = prefs.getString('custom_alarm_sound_path');
    });
  }

  Future<void> _pickSound() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result == null || result.files.single.path == null) return;

      final selectedFile = File(result.files.single.path!);
      final extension = result.files.single.extension?.toLowerCase();

      // iOS restriction check
      if (Platform.isIOS && extension != 'wav' && extension != 'caf' && extension != 'aiff') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('iOS requires custom sounds to be in .wav, .caf, or .aiff format.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      Directory targetDir;
      if (Platform.isIOS) {
        final libDir = await getLibraryDirectory();
        targetDir = Directory('${libDir.path}/Sounds');
      } else {
        targetDir = await getApplicationDocumentsDirectory();
      }

      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final fileName = result.files.single.name;
      final savedFile = await selectedFile.copy('${targetDir.path}/$fileName');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('custom_alarm_sound_path', savedFile.path);

      setState(() {
        _customSoundPath = savedFile.path;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Alarm sound updated: $fileName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting sound: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _clearSound() async {
    if (_isPlayingPreview) {
      await _previewPlayer.stop();
      setState(() => _isPlayingPreview = false);
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_alarm_sound_path');

    if (_customSoundPath != null) {
      try {
        final file = File(_customSoundPath!);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }

    setState(() {
      _customSoundPath = null;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reverted to default alarm sound.')),
      );
    }
  }

  Future<void> _togglePreview() async {
    if (_customSoundPath == null) return;

    if (_isPlayingPreview) {
      await _previewPlayer.stop();
      setState(() => _isPlayingPreview = false);
    } else {
      try {
        await _previewPlayer.stop();
        await _previewPlayer.setReleaseMode(ReleaseMode.loop);
        await _previewPlayer.play(DeviceFileSource(_customSoundPath!));
        setState(() => _isPlayingPreview = true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error playing preview: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: widget.onMenuPressed != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: widget.onMenuPressed,
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          _buildSectionHeader('Theme'),
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              final isDark = themeMode == ThemeMode.dark;
              return SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Toggle night dark blue / light interface'),
                value: isDark,
                activeThumbColor: theme.colorScheme.primary,
                onChanged: (bool value) {
                  context.read<ThemeCubit>().toggleTheme();
                },
              );
            },
          ),
          const Divider(),
          _buildSectionHeader('Notifications'),
          SwitchListTile(
            title: const Text('Enable Notifications'),
            subtitle: const Text('Get alerts when near destination'),
            value: _enableNotifications,
            activeThumbColor: theme.colorScheme.primary,
            onChanged: (bool value) async {
              setState(() {
                _enableNotifications = value;
              });
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('enable_notifications', value);
            },
          ),
          const Divider(),
          _buildSectionHeader('Location'),
          SwitchListTile(
            title: const Text('High Accuracy GPS'),
            subtitle: const Text('More accurate tracking (uses more battery)'),
            value: _highAccuracy,
            activeThumbColor: theme.colorScheme.primary,
            onChanged: (bool value) async {
              setState(() {
                _highAccuracy = value;
              });
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('high_accuracy_gps', value);
            },
          ),
          ListTile(
            title: const Text('Default Alarm Radius'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Slider(
                  value: _defaultRadius,
                  min: 100,
                  max: 2000,
                  divisions: 19,
                  activeColor: theme.colorScheme.primary,
                  label: '${_defaultRadius.round()}m',
                  onChanged: (double value) {
                    setState(() {
                      _defaultRadius = value;
                    });
                  },
                  onChangeEnd: (double value) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setDouble('default_alarm_radius', value);
                  },
                ),
              ],
            ),
            trailing: Text(
              '${_defaultRadius.round()}m',
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const Divider(),
          _buildSectionHeader('Alarm Sound'),
          ListTile(
            title: const Text('Custom Alarm Sound'),
            subtitle: Text(
              _customSoundPath != null
                  ? _customSoundPath!.split('/').last
                  : 'System default (Alarm tone)',
              style: TextStyle(
                color: _customSoundPath != null ? Colors.amberAccent : Colors.grey,
                fontWeight: _customSoundPath != null ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_customSoundPath != null) ...[
                  IconButton(
                    icon: Icon(
                      _isPlayingPreview ? Icons.stop_circle : Icons.play_circle,
                      color: Colors.amberAccent,
                    ),
                    onPressed: _togglePreview,
                    tooltip: 'Test Sound',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: _clearSound,
                    tooltip: 'Remove Custom Sound',
                  ),
                ],
                IconButton(
                  icon: const Icon(Icons.upload_file),
                  onPressed: _pickSound,
                  tooltip: 'Upload Sound',
                ),
              ],
            ),
          ),
          const Divider(),
          _buildSectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Alert Alarmer'),
            subtitle: Text('Version 1.0.0'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
