import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  final String currentSortMode;
  final Function(String) onSortChanged;

  const SettingsScreen({
    super.key,
    required this.currentSortMode,
    required this.onSortChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _selectedSortMode;

  @override
  void initState() {
    super.initState();
    _selectedSortMode = widget.currentSortMode;
  }

  void _updateSortMode(String? value) {
    if (value != null) {
      setState(() {
        _selectedSortMode = value;
      });
      widget.onSortChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const ListTile(
            title: Text(
              'Sort Notes',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          RadioListTile(
            value: 'recent',
            groupValue: _selectedSortMode,
            onChanged: _updateSortMode,
            title: const Text('Sort by Recent'),
          ),
          RadioListTile(
            value: 'alpha',
            groupValue: _selectedSortMode,
            onChanged: _updateSortMode,
            title: const Text('Sort A-Z'),
          ),
          const Divider(),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return ListTile(
                leading: const Icon(Icons.color_lens),
                title: const Text('Theme'),
                trailing: DropdownButton<AppThemeMode>(
                  value: themeProvider.themeMode,
                  items: const [
                    DropdownMenuItem(
                      value: AppThemeMode.system,
                      child: Text('System Default'),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.light,
                      child: Text('Light'),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.dark,
                      child: Text('Dark'),
                    ),
                  ],
                  onChanged: (mode) {
                    if (mode != null) {
                      themeProvider.setTheme(mode);
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
