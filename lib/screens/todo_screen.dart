import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class ToDoScreen extends StatefulWidget {
  const ToDoScreen({super.key});

  @override
  State<ToDoScreen> createState() => _ToDoScreenState();
}

class _ToDoScreenState extends State<ToDoScreen> {
  final _todoController = TextEditingController();

  CollectionReference get _todosRef {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('todos');
  }

  void _addTodo() {
    final text = _todoController.text.trim();
    if (text.isEmpty) return;
    _todosRef.add({
      'text': text,
      'done': false,
      'pinned': false,
      'created_at': Timestamp.now(),
    });
    _todoController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: _todosRef.orderBy('created_at', descending: true).snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return const Center(child: Text('No tasks yet.'));
          }

          final docs = snap.data!.docs;

          final pinned = <QueryDocumentSnapshot>[];
          final active = <QueryDocumentSnapshot>[];
          final done = <QueryDocumentSnapshot>[];

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['done'] == true) {
              done.add(doc);
            } else if (data['pinned'] == true) {
              pinned.add(doc);
            } else {
              active.add(doc);
            }
          }

          final all = <Widget>[];

          if (pinned.isNotEmpty) {
            all.add(const Padding(
              padding: EdgeInsets.only(top: 10, bottom: 4),
              child: Text("📌 Pinned",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ));
            for (var doc in pinned) {
              final data = doc.data() as Map<String, dynamic>;
              all.add(_buildTile(doc, data, isPinned: true, isDark: isDark));
            }
          }

          for (var doc in active) {
            final data = doc.data() as Map<String, dynamic>;
            all.add(_buildTile(doc, data, isDark: isDark));
          }

          if (done.isNotEmpty) {
            all.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '✅ Completed',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            );
            for (var doc in done) {
              final data = doc.data() as Map<String, dynamic>;
              all.add(_buildTile(doc, data, isDark: isDark));
            }
          }

          return ListView(
            padding:
                const EdgeInsets.only(bottom: 80, top: 12, left: 8, right: 8),
            children: all,
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: MediaQuery.of(context).viewInsets,
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _todoController,
                  decoration: const InputDecoration(
                    hintText: 'Add a new task...',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _addTodo(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addTodo,
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile(QueryDocumentSnapshot doc, Map<String, dynamic> data,
      {bool isPinned = false, required bool isDark}) {
    final isDone = data['done'] ?? false;
    final isItemPinned = data['pinned'] ?? false;

    final bgColor = isPinned
        ? (isDark ? const Color(0xFF3949AB) : const Color(0xFFD1C4E9))
        : Colors.transparent;

    return Slidable(
      key: ValueKey(doc.id),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.5,
        children: [
          SlidableAction(
            onPressed: (_) {
              doc.reference.update({'pinned': !isItemPinned});
            },
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            icon: isItemPinned ? Icons.push_pin_outlined : Icons.push_pin,
            label: isItemPinned ? 'Unpin' : 'Pin',
          ),
          SlidableAction(
            onPressed: (_) => doc.reference.delete(),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Delete',
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ListTile(
          leading: Checkbox(
            value: isDone,
            onChanged: (v) {
              doc.reference.update({
                'done': v,
                'pinned': false, // ✅ Auto-unpin on complete
              });
            },
          ),
          title: Text(
            data['text'] ?? '',
            style: TextStyle(
              decoration: isDone ? TextDecoration.lineThrough : null,
              color: isDone ? Colors.grey : null,
            ),
          ),
        ),
      ),
    );
  }
}
