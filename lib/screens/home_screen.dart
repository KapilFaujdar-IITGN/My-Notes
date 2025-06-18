// start --- imports
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../theme/theme_provider.dart';
import 'note_editor.dart';
import 'about_screen.dart';
import 'todo_screen.dart';
// --- end

// start --- HomeScreen widget with state
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
// --- end

// start --- HomeScreen state class
class _HomeScreenState extends State<HomeScreen> {
  bool _prefsLoaded = false;
  bool _isGrid = true;
  String _sortMode = 'recent';
  bool _showFavouritesOnly = false;
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  bool _isThemeExpanded = false;
  

@override
void initState() {
  super.initState();
  _loadGridPreference();
}

void _loadGridPreference() async {
  final prefs = await SharedPreferences.getInstance();
  setState(() {
    _isGrid = prefs.getBool('isGridView') ?? true;
    _prefsLoaded = true; // tell UI we're ready
  });
}

void _toggleView() async {
  final prefs = await SharedPreferences.getInstance();
  setState(() {
    _isGrid = !_isGrid;
    prefs.setBool('isGridView', _isGrid);
  });
}


  Set<String> _selectedNotes = {};

  Widget _buildDrawerCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: Colors.deepPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _deleteSelectedNotes() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final notesRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('notes');
    for (var id in _selectedNotes) {
      await notesRef.doc(id).delete();
    }
    setState(() => _selectedNotes.clear());
  }

  void _togglePinSelectedNotes(bool pin) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final notesRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('notes');
    for (var id in _selectedNotes) {
      await notesRef.doc(id).update({'pinned': pin});
    }
    setState(() => _selectedNotes.clear());
  }

  void _clearSelection() {
    setState(() => _selectedNotes.clear());
  }

  @override
  Widget build(BuildContext context) {
    if (!_prefsLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final notesRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('notes');
    Query notesQuery = notesRef;
    if (_sortMode == 'recent') {
      notesQuery = notesQuery.orderBy('updated_at', descending: true);
    }

    return Scaffold(
      drawerEdgeDragWidth: 100,
      appBar: AppBar(
        title: Text(_selectedNotes.isEmpty ? (_currentPage == 0 ? 'My Notes' : 'My Tasks') : '${_selectedNotes.length} selected'),
        leading: _selectedNotes.isNotEmpty
            ? IconButton(icon: const Icon(Icons.close), onPressed: _clearSelection)
            : null,
        actions: [
          if (_selectedNotes.isNotEmpty) ...[
            IconButton(icon: const Icon(Icons.push_pin), onPressed: () => _togglePinSelectedNotes(true)),
            IconButton(icon: const Icon(Icons.push_pin_outlined), onPressed: () => _togglePinSelectedNotes(false)),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _deleteSelectedNotes),
          ] else ...[
            if (_currentPage == 0)
            IconButton(
              icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
              onPressed: _toggleView,
            ),
            if (_currentPage == 0)
              IconButton(
                icon: Icon(_sortMode == 'recent' ? Icons.schedule : Icons.sort_by_alpha),
                tooltip: _sortMode == 'recent' ? 'Sort by A-Z' : 'Sort by Recent',
                onPressed: () {
                  setState(() => _sortMode = _sortMode == 'recent' ? 'alpha' : 'recent');
                },
              ),
          ]
        ],
      ),
      drawer: Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Notes App', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),

            _buildDrawerCard(icon: Icons.notes, title: 'All Notes', onTap: () {
              Navigator.pop(context);
              setState(() => _showFavouritesOnly = false);
            }),

            _buildDrawerCard(icon: Icons.favorite, title: 'Favourites', onTap: () {
              Navigator.pop(context);
              setState(() => _showFavouritesOnly = true);
            }),

            const SizedBox(height: 24),

            /// 🎨 Theme Card with Expandable Section
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.color_lens, color: Colors.deepPurple),
                    title: const Text('Theme', style: TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Icon(_isThemeExpanded ? Icons.expand_less : Icons.chevron_right),
                    onTap: () {
                      setState(() {
                        _isThemeExpanded = !_isThemeExpanded;
                      });
                    },
                  ),
                  if (_isThemeExpanded)
                    Consumer<ThemeProvider>(
                      builder: (context, themeProvider, _) {
                        return Column(
                          children: AppThemeMode.values.map((mode) {
                            return RadioListTile<AppThemeMode>(
                              dense: true,
                              title: Text(mode.toString().split('.').last),
                              value: mode,
                              groupValue: themeProvider.themeMode,
                              onChanged: (newMode) {
                                if (newMode != null) {
                                  themeProvider.setTheme(newMode);
                                }
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildDrawerCard(icon: Icons.logout, title: 'Logout', onTap: () async {
              Navigator.pop(context);
              await FirebaseAuth.instance.signOut();
            }),

            _buildDrawerCard(icon: Icons.info_outline, title: 'About', onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
            }),

            const SizedBox(height: 24),
            const Center(child: Text('Version 1.0.0', style: TextStyle(fontSize: 12, color: Colors.grey))),
          ],
        ),
      ),
    ),

      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentPage = index),
              children: [
                _buildNotesView(notesQuery),
                const ToDoScreen(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SmoothPageIndicator(
              controller: _pageController,
              count: 2,
              effect: WormEffect(dotHeight: 10, dotWidth: 10, activeDotColor: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
      floatingActionButton: _currentPage == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: FloatingActionButton.extended(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoteEditor())),
                label: const Text("Create Note"),
                icon: const Icon(Icons.edit_note_outlined),
              ),
            )
          : null,
    );
  }

  Widget _buildNotesView(Query notesQuery) {
    return StreamBuilder<QuerySnapshot>(
      stream: notesQuery.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No notes yet.'));
        }
        final docs = snapshot.data!.docs;
        final sorted = [...docs];
        sorted.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aPinned = (aData['pinned'] ?? false) == true ? 1 : 0;
          final bPinned = (bData['pinned'] ?? false) == true ? 1 : 0;
          if (aPinned != bPinned) return bPinned.compareTo(aPinned);
          if (_sortMode == 'alpha') {
            return (aData['title'] ?? '').toString().compareTo((bData['title'] ?? '').toString());
          } else {
            final aTime = (aData['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now();
            final bTime = (bData['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now();
            return bTime.compareTo(aTime);
          }
        });
        final displayDocs = _showFavouritesOnly ? sorted.where((doc) => (doc['favorite'] ?? false) == true).toList() : sorted;
        return _isGrid
            ? GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.5,
                ),
                itemCount: displayDocs.length,
                itemBuilder: (context, index) => _buildNoteCard(displayDocs[index], context),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: displayDocs.length,
                itemBuilder: (context, index) => _buildNoteCard(displayDocs[index], context),
              );
      },
    );
  }

  Widget _buildNoteCard(DocumentSnapshot doc, BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['title'] ?? 'Untitled';
    final content = (data['delta'] != null && data['delta'].isNotEmpty) ? (data['delta'][0]['insert'] ?? '') : '';
    final lastUpdated = (data['updated_at'] as Timestamp?)?.toDate();
    final isPinned = (data['pinned'] ?? false) == true;
    final isFav = (data['favorite'] ?? false) == true;
    final isSelected = _selectedNotes.contains(doc.id);

    return GestureDetector(
      onLongPress: () => setState(() => _selectedNotes.add(doc.id)),
      onTap: () {
        if (_selectedNotes.isNotEmpty) {
          setState(() {
            if (isSelected) {
              _selectedNotes.remove(doc.id);
              if (_selectedNotes.isEmpty) _clearSelection();
            } else {
              _selectedNotes.add(doc.id);
            }
          });
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditor(noteId: doc.id, existingData: data)));
        }
      },
      child: Card(
        elevation: 4,
        color: isSelected
        ? Theme.of(context).brightness == Brightness.dark
            ? Colors.deepPurple.shade900 // For dark mode
            : Colors.deepPurple.shade50  // For light mode
        : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (isPinned)
                    const Icon(Icons.push_pin, size: 18, color: Colors.deepPurple),
                  if (isFav)
                    const Icon(Icons.favorite, size: 18, color: Colors.pinkAccent),
                ],
              ),
              const SizedBox(height: 8),
              Text(content.toString().trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12)),
              if (lastUpdated != null)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(DateFormat('dd MMM yyyy, hh:mm a').format(lastUpdated), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
// --- end
