import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'note_editor.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final notesRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notes')
        .where('favorite', isEqualTo: true) // ✅ Only favorite notes
        .orderBy('updated_at', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorite Notes'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: notesRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No favorite notes found.'));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: docs.length,
            itemBuilder: (context, index) => _buildNoteCard(docs[index], context),
          );
        },
      ),
    );
  }

  Widget _buildNoteCard(DocumentSnapshot doc, BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['title'] ?? 'Untitled';
    final content = (data['delta'] != null && data['delta'].isNotEmpty)
        ? (data['delta'][0]['insert'] ?? '')
        : '';
    final lastUpdated = (data['updated_at'] as Timestamp?)?.toDate();
    final isPinned = (data['pinned'] ?? false) == true;
    final isFav = (data['favorite'] ?? false) == true;

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NoteEditor(noteId: doc.id, existingData: data),
        ),
      ),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isPinned) const Icon(Icons.push_pin, size: 18),
                  if (isFav) const Icon(Icons.favorite, size: 18, color: Colors.red),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                content.toString().trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
              ),
              if (lastUpdated != null)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    DateFormat('dd MMM yyyy, hh:mm a').format(lastUpdated),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
