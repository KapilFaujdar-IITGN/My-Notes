// --- start: Imports ---
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
// --- end: Imports ---

// --- start: NoteEditor StatefulWidget and constructor ---
class NoteEditor extends StatefulWidget {
  final String? noteId;
  final Map<String, dynamic>? existingData;

  const NoteEditor({
    super.key,
    this.noteId,
    this.existingData,
  });

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}
// --- end ---

class _NoteEditorState extends State<NoteEditor> with WidgetsBindingObserver, TickerProviderStateMixin {
  late quill.QuillController _quillController;
  late final DocumentReference noteRef;
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _editorFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  bool _isSaving = false;
  bool _isFavorite = false;
  bool _isPinned = false;
  bool _isKeyboardVisible = false;

  Timer? _debounceTimer;
  late AnimationController _favController;
  late Animation<double> _favScale;
  late AnimationController _pinController;
  late Animation<double> _pinRotate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    noteRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notes')
        .doc(widget.noteId ?? FirebaseFirestore.instance.collection('notes').doc().id);

    if (widget.existingData != null) {
      final deltaJson = widget.existingData!['delta'] ?? [];
      _titleController.text = widget.existingData!['title'] ?? '';
      _quillController = quill.QuillController(
        document: quill.Document.fromJson(List.from(deltaJson)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      _isFavorite = widget.existingData!['favorite'] ?? false;
      _isPinned = widget.existingData!['pinned'] ?? false;
    } else {
      _quillController = quill.QuillController.basic();
    }

    _titleController.addListener(() {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _saveNote();
      });
    });

    _quillController.addListener(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCursor();
      });
    });

    _favController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _favScale = Tween<double>(begin: 1.0, end: 1.3).chain(CurveTween(curve: Curves.easeOut)).animate(_favController);

    _pinController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _pinRotate = Tween<double>(begin: 0.0, end: 0.125).chain(CurveTween(curve: Curves.easeOut)).animate(_pinController);

    if (_isFavorite) _favController.forward();
    if (_isPinned) _pinController.forward();
  }

  bool _hasChanged() {
    final currentTitle = _titleController.text.trim();
    final currentDelta = _quillController.document.toDelta().toJson();
    final previousTitle = widget.existingData?['title']?.toString().trim() ?? '';
    final previousDelta = widget.existingData?['delta'];
    final favChanged = (_isFavorite != (widget.existingData?['favorite'] ?? false));
    final pinChanged = (_isPinned != (widget.existingData?['pinned'] ?? false));
    return currentTitle != previousTitle ||
           currentDelta.toString() != previousDelta.toString() ||
           favChanged ||
           pinChanged;
  }

  void _scrollToCursor() {
    final selection = _quillController.selection;
    if (!selection.isValid) return;

    final renderEditor = _editorFocusNode.context?.findRenderObject();
    if (renderEditor == null) return;

    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.offset;
      final targetScroll = currentScroll + 40.0;

      if (targetScroll <= maxScroll) {
        _scrollController.animateTo(
          targetScroll,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    }
  }

  Future<void> _saveNote() async {
    if (_isSaving || !_hasChanged()) return;
    setState(() => _isSaving = true);

    try {
      final content = _quillController.document.toDelta().toJson();
      final title = _titleController.text.trim();
      final localTimestamp = DateTime.now();

      await noteRef.set({
        'title': title.isEmpty ? 'Untitled Note' : title,
        'delta': content,
        'updated_at': localTimestamp,
        'favorite': _isFavorite,
        'pinned': _isPinned,
      }, SetOptions(merge: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save note: \$e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteNoteAndGoHome() async {
    if (mounted) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
      Tween<double>(begin: 1.0, end: 0.0).animate(controller);

      await controller.forward();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note deleted'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await Future.delayed(const Duration(milliseconds: 300));
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    await noteRef.delete();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounceTimer?.cancel();
    _quillController.dispose();
    _titleController.dispose();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    _favController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;
    final newValue = bottomInset > 0.0;
    if (_isKeyboardVisible != newValue) {
      setState(() => _isKeyboardVisible = newValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          widget.noteId == null ? 'New Note' : 'Edit Note',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          AnimatedBuilder(
            animation: _pinController,
            builder: (_, __) => Transform.rotate(
              angle: _pinRotate.value * 3.1416 * 2,
              child: IconButton(
                icon: Icon(
                  _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: _isPinned ? colorScheme.primary : null,
                ),
                onPressed: () {
                  setState(() => _isPinned = !_isPinned);
                  if (_isPinned) {
                    _pinController.forward();
                  } else {
                    _pinController.reverse();
                  }
                  _saveNote();
                },
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _favController,
            builder: (_, child) => Transform.scale(
              scale: _favScale.value,
              child: IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.pink : null,
                ),
                onPressed: () {
                  setState(() => _isFavorite = !_isFavorite);
                  if (_isFavorite) {
                    _favController.forward();
                  } else {
                    _favController.reverse();
                  }
                  _saveNote();
                },
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: colorScheme.error),
            onPressed: _deleteNoteAndGoHome,
          ),
        ],
      ),
      body: PopScope(
        canPop: true,
        onPopInvokedWithResult: (bool didPop, dynamic result) async {
          await _saveNote();
          if (!didPop && context.mounted) {
            Navigator.of(context).maybePop();
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: colorScheme.surfaceContainerHighest,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _titleController,
                      decoration: const InputDecoration.collapsed(hintText: 'Title your masterpiece...'),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: colorScheme.surface,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: quill.QuillEditor(
                        scrollController: _scrollController,
                        focusNode: _editorFocusNode,
                        configurations: quill.QuillEditorConfigurations(
                          controller: _quillController,
                          scrollBottomInset: MediaQuery.of(context).viewInsets.bottom,
                          padding: EdgeInsets.zero,
                          scrollable: true,
                          autoFocus: true,
                          readOnly: false,
                          expands: false,
                          showCursor: true,
                          paintCursorAboveText: true,
                          enableInteractiveSelection: true,
                          enableSelectionToolbar: true,
                          customStyles: quill.DefaultStyles(),
                        ),
                      ),
                    ),
                  ),
                  if (_isKeyboardVisible)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        height: 52,
                        child: quill.QuillToolbar.simple(
                          configurations: quill.QuillSimpleToolbarConfigurations(
                            controller: _quillController,
                            toolbarSize: 28,
                            multiRowsDisplay: false,
                            showFontSize: false,
                            showFontFamily: false,
                            headerStyleType: quill.HeaderStyleType.buttons,
                            showBoldButton: true,
                            showItalicButton: true,
                            showStrikeThrough: false,
                            showAlignmentButtons: false,
                            showListNumbers: false,
                            showListBullets: true,
                            showCodeBlock: false,
                            showInlineCode: false,
                            showSubscript: false,
                            showSuperscript: false,
                            showLink: false,
                            showUndo: true,
                            showRedo: true,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

final ThemeData pastelLightTheme = ThemeData(
  colorScheme: ColorScheme.light(
    primary: Color(0xFF8E7CC3),
    surface: Color(0xFFF3F0FF),
    surfaceContainerHighest: Color(0xFFFFFFFF),
    error: Color(0xFFDA4F49),
  ),
);

final ThemeData pastelDarkTheme = ThemeData(
  colorScheme: ColorScheme.dark(
    primary: Color(0xFFB39DDB),
    surface: Color(0xFF3B3B4F),
    surfaceContainerHighest: Color(0xFF494961),
    error: Color(0xFFFF6E6E),
  ),
);
